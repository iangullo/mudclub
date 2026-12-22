require "test_helper"

class Calendar::EventsControllerTest < ActionDispatch::IntegrationTest
	setup do
		@team     = teams(:senior_a)
		@club     = @team.club
		@location = locations(:home_court)
		@admin    = users(:admin_user)
		@admin.update!(role: :admin)

		mgr_member = Membership.create!(
			person: @admin.person,
			club: @club,
			kind: :board_member,
			status: :active,
			joined_on: 1.month.ago.to_date
		)
		Assignment.create!(
			membership: mgr_member,
			kind: :club_manager,
			status: :active,
			starts_on: 1.month.ago.to_date
		)

		sign_in @admin
	end

	# ─── Authorization ───────────────────────────────────────

	test "unauthenticated visitor is denied access to events index" do
		sign_out @admin
		get club_team_events_path(@club, @team)
		assert_redirected_to root_path
	end

	# ─── Index (HTML & ICS) ──────────────────────────────────

	test "GET index renders team calendar in HTML and exports ICS" do
		get club_team_events_path(@club, @team)
		assert_response :success

		get club_team_events_path(@club, @team, format: :ics)
		assert_response :success
		assert_includes response.content_type, "text/calendar"
	end

	# ─── Show (Match, Training, Holiday, ICS) ────────────────

	test "GET show renders match event via Basketball match presenter" do
		match = Calendar::Event.create!(
			club: @club,
			team: @team,
			kind: :match,
			location: @location,
			start_time: 2.days.from_now,
			end_time: 2.days.from_now + 90.minutes,
			name: "Rival BC"
		)

		get club_team_event_path(@club, @team, match.generic)
		assert_response :success

		get club_team_event_path(@club, @team, match.generic, format: :ics)
		assert_response :success
		assert_includes response.content_type, "text/calendar"
	end

	test "GET show renders training event via Training presenter" do
		training = Calendar::Event.create!(
			club: @club,
			team: @team,
			kind: :training,
			location: @location,
			start_time: 1.day.from_now
		)

		get club_team_event_path(@club, @team, training.generic)
		assert_response :success
	end

		test "GET new and GET edit render event forms" do
		get new_club_team_event_path(@club, @team, kind: :match)
		assert_response :success

		match = Calendar::Event.create!(
			club: @club,
			team: @team,
			kind: :match,
			location: @location,
			start_time: 2.days.from_now,
			name: "Rival BC"
		)
		get edit_club_team_event_path(@club, @team, match.generic)
		assert_response :success
	end

	# ─── Create ──────────────────────────────────────────────

	test "GET new instantiates specific event subclass with team and presenter" do
		get new_club_team_event_path(@club, @team, kind: :training)
		assert_response :success
		assert_includes response.body, @team.category.name
		assert_includes response.body, @team.division.name
		assert_select "input[name='event[team_id]'][value='#{@team.id}']"

		get new_club_team_event_path(@club, @team, kind: :match)
		assert_response :success
		assert_includes response.body, @team.category.name
		assert_includes response.body, @team.division.name
		assert_select "input[name='event[team_id]'][value='#{@team.id}']"
	end


	test "POST create builds a new match event for team" do
		assert_difference -> { Calendar::Event.count }, 1 do
			post club_team_events_path(@club, @team), params: {
				event: {
					club_id: @club.id,
					team_id: @team.id,
					kind: "match",
					name: "CB Sevilla",
					home: true,
					location_id: @location.id,
					start_date: Date.tomorrow.to_s,
					hour: "18",
					min: "30",
					duration: 90
				}
			}
		end

		created = Calendar::Event.order(:created_at).last
		assert_equal "CB Sevilla", created.name
		assert_equal @team, created.team
		assert_response :redirect
	end

	test "club-wide holiday lifecycle: new, create, show, and destroy without a team" do
		get new_club_event_path(@club, kind: :holiday)
		assert_response :success

		season_teams = @club.teams.for_season(Season.search_date(Date.tomorrow)).count

		assert_difference -> { Calendar::Event.club_events.count }, 1 do
			assert_difference -> { Calendar::Event.count }, 1 + season_teams do
				post club_events_path(@club), params: {
					event: {
						club_id: @club.id,
						kind: "holiday",
						name: "Club Anniversary",
						start_date: Date.tomorrow.to_s
					}
				}
			end
		end

		holiday = Calendar::Event.club_events.holidays.order(:created_at).last
		assert_nil holiday.team_id
		assert_redirected_to club_events_path(@club, start_date: holiday.start_date)

		get club_event_path(@club, holiday.generic)
		assert_response :success

		assert_difference -> { Calendar::Event.count }, -(1 + season_teams) do
			delete club_event_path(@club, holiday.generic)
		end
		assert_redirected_to club_events_path(@club, start_date: holiday.start_date)
	end

	# ─── Update (Attendance & Match Stats) ───────────────────

	test "PATCH update records athlete attendance on training event" do
		member = Membership.create!(
			person: people(:bob),
			club: @club,
			kind: :athlete,
			status: :active,
			joined_on: 1.month.ago.to_date
		)
		athlete = Assignment.create!(
			membership: member,
			team: @team,
			kind: :athlete,
			status: :active,
			starts_on: 1.month.ago.to_date,
			number: "7"
		)
		training = Calendar::Event.create!(
			club: @club,
			team: @team,
			kind: :training,
			location: @location,
			start_time: Time.current
		)

		assert_difference -> { Calendar::Attendance.count }, 1 do
			patch club_team_event_path(@club, @team, training), params: {
				event: {
					athlete_assignment_ids: [ athlete.id ]
				}
			}
		end

		assert_response :redirect
		assert training.attendances.find_by(assignment: athlete)&.present?
	end

	test "PATCH update persists match period scores through Sport::StatWriter" do
		match = Calendar::Event.create!(
			club: @club,
			team: @team,
			kind: :match,
			location: @location,
			start_time: Time.current,
			name: "CB Triana",
			home: true
		)

		patch club_team_event_path(@club, @team, match), params: {
			event: {
				stats_attributes: {
					"0" => {
						"ours_q1_1" => "18",
						"opps_q1_1" => "14"
					}
				}
			}
		}

		assert_response :redirect
		score = @team.sport.specific.match_score(match.id)
		assert_equal 18, score.dig(:q1, :ours)
		assert_equal 14, score.dig(:q1, :opps)
	end

	# ─── Update Targets ──────────────────────────────────────

	test "PATCH update creates EventTarget from nested params" do
		training = training = Calendar::Event.create!(
			club: @club,
			team: @team,
			kind: :training,
			location: @location,
			start_time: 1.day.from_now
		)

		assert_difference -> { Calendar::EventTarget.count }, +1 do
			patch club_team_event_path(@club, @team, training), params: {
				event: {
					event_targets_attributes: {
						"0" => {
							target_attributes: {
								concept: "__ControllerEventTarget__",
								focus: :defense,
								aspect: :collective
							}
						}
					}
				}
			}
		end

		assert_redirected_to club_team_event_path(@club, @team, training)
	end


	# ─── Task edition & addition ─────────────────────────────

	test "GET add_task and edit_task load initial drill and update on drill selection" do
		drill    = drills(:warmup)
		training = Calendar::Event.create!(
			club: @club,
			team: @team,
			kind: :training,
			location: @location,
			start_time: 1.day.from_now
		)

		get add_task_club_team_event_path(@club, @team, training)
		assert_response :success

		get add_task_club_team_event_path(@club, @team, training, event: { task: { drill_id: drill.id } })
		assert_response :success
		assert_includes response.body, drill.description if drill.steps.empty?
	end

	# ─── Match outings ───────────────────────────────────────

	test "PATCH update persists athlete outings at the correct quarter" do
		# U14 team — one of the rulesets with :outings in DEFAULT_LIMITS
		basketball = @team.sport.specific
		cat = Category.create!(
			age_group: "U14", sex: "mixed",
			min_years: 12, max_years: 14,
			rules: basketball.rules.enum[:u14],
			sport: @team.sport
		)
		u14 = Team.create!(
			club: @club, season: @team.season, category: cat,
			division: @team.division, sport: @team.sport,
			homecourt: @location, locked: false
		)

		# Athlete in that team
		member = Membership.create!(
			person: people(:bob), club: @club,
			kind: :athlete, status: :active, joined_on: 1.month.ago.to_date
		)
		assignment = Assignment.create!(
			membership: member, team: u14,
			kind: :athlete, status: :active,
			starts_on: 1.month.ago.to_date, number: "7"
		)

		# The match
		match = Calendar::Event.create!(
			club: @club, team: u14, kind: :match,
			location: @location, start_time: Time.current, name: "Rival BC"
		)
		Calendar::Attendance.create!(event: match, assignment: assignment, status: :present)

		# Submit outings — the shape the form produces for this team
		patch club_team_event_path(@club, u14, match), params: {
			event:   { kind: :match, stats_attributes: { "0" => {} } },
			outings: { "#{assignment.id}_q1" => "1", "#{assignment.id}_q2" => "0" }
		}

		stat = match.stats.find_by(
			kind: :athlete, athlete_id: assignment.id, period: 1, concept: 25
		)
		assert stat,     "outing must be stored at period 1, concept q1 (id 25)"
		assert_equal 1,  stat.value
	end

	# ─── Destroy ─────────────────────────────────────────────

	test "DELETE destroy removes event and redirects to team" do
		training = Calendar::Event.create!(
			club: @club,
			team: @team,
			kind: :training,
			location: @location,
			start_time: 3.days.from_now
		)

		assert_difference -> { Calendar::Event.count }, -1 do
			delete club_team_event_path(@club, @team, training)
		end

		assert_redirected_to club_team_path(@club, @team)
	end
end
