require "test_helper"

class TeamsHelperTest < ActionView::TestCase
	include ApplicationHelper
	include ParticipationHelper
	include RoutingHelper

	setup do
		@club   = clubs(:mudclub)
		@season = seasons(:current)
		@team   = teams(:senior_a)
		@device = "desktop"
		@rdx    = nil
		@user   = nil
		@policy = Class.new do
			def show?                  = true
			def create?                = true
			def edit?                  = true
			def destroy?               = true
			def roster?                = true
			def targets?               = true
			def plan?                  = true
			def edit_roster?           = true
			def accepts_registrations? = true
		end.new
	end

	# ── team_header ───────────────────────────────────────────

	test "team_header renders team category, lock status, and division in show mode" do
		rows = team_header(title: @team.name)
		flat = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :label && f[:value] == @team.category.name }
		assert flat.any? { |f| f[:kind] == :symbol && f.dig(:symbol, :concept) == :lock }
		assert flat.any? { |f| f[:kind] == :text && f[:value].include?(@team.season.name) }
	end

	test "team_header renders season search collection when search: true" do
		rows = team_header(title: Team.label(:plural), search: true)
		flat = rows.flatten.grep(Hash)

		search_field = flat.find { |f| f[:kind] == :search_collection && f[:key] == :season_id }
		assert_not_nil search_field
		assert_equal({ key: :club_id, value: @club.id }, search_field[:filter])
	end

	test "team_header renders editable name, season, and locked checkbox when edit: true" do
		rows = team_header(title: Team.act(:edit), edit: true)
		flat = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :text_box && f[:key] == :name }
		assert flat.any? { |f| f[:kind] == :select_collection && f[:key] == :season_id }
		assert flat.any? { |f| f[:kind] == :label_checkbox && f[:key] == :locked }
	end

	test "team_header falls back to current_user subtitle when @team is nil" do
		@team = nil
		rows  = team_header(title: Team.label(:plural))
		flat  = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :subtitle && f[:value] == current_user.s_name }
	end

	# ── team_links & team_coaches ─────────────────────────────

	test "team_links builds jump buttons gated by policy" do
		links = team_links.first
		assert_equal 4, links.size
		assert links.all? { |b| b[:kind] == :button && b.dig(:button, :kind) == :jump }
	end

	test "team_coaches renders only gap rows when team has no coaches" do
		@team.assignments.where(kind: [ :head_coach, :assistant_coach ]).delete_all
		rows = team_coaches
		assert_equal 2, rows.size
	end

	test "team_coaches renders coach link and contact when coaches exist" do
		member = Membership.create!(
			person: people(:alice), club: @club, kind: :coach,
			status: :active, joined_on: 1.month.ago.to_date
		)
		Assignment.create!(
			membership: member, team: @team, kind: :head_coach,
			status: :active, starts_on: 1.month.ago.to_date
		)

		rows = team_coaches
		flat = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :button && f.dig(:button, :label) == member.person.s_name }
		assert flat.any? { |f| f[:kind] == :contact }
	end

	# ── team_form ─────────────────────────────────────────────

	test "team_form renders core selectors and optional coach checkboxes" do
		@eligible_coaches = []
		rows_no_coaches = team_form(:new)
		refute rows_no_coaches.flatten.grep(Hash).any? { |f| f[:key] == :coach_membership_ids }

		@eligible_coaches = [ [ people(:alice).s_name, people(:alice).id ] ]
		rows_with_coaches = team_form(:edit)
		flat = rows_with_coaches.flatten.grep(Hash)

		assert flat.any? { |f| f[:key] == :nick }
		assert flat.any? { |f| f[:key] == :category_id }
		assert flat.any? { |f| f[:key] == :division_id }
		assert flat.any? { |f| f[:key] == :homecourt_id }
		assert flat.any? { |f| f[:kind] == :select_checkboxes && f[:key] == :coach_membership_ids }
	end

	# ── team_table & public_team_table ────────────────────────

	test "team_table renders desktop columns with athlete count and total row" do
		tbl = team_table(teams: [ @team ])

		assert_equal 2, tbl[:rows].size # 1 team row + 1 total row
		assert_equal @team.name, tbl[:rows].first[:items][0][:value]
	end

	test "team_table omits category, division, and total row on mobile" do
		@device = "mobile"
		tbl     = team_table(teams: [ @team ])

		assert_equal 1, tbl[:rows].size # no total row on mobile
	end

	test "public_team_table links to slots modal and includes birth years" do
		tbl = public_team_table(teams: [ @team ])

		assert_equal 1, tbl[:rows].size
		assert_equal :modal, tbl[:rows].first[:frame]
		assert_includes tbl[:rows].first[:url], "slots"
	end

	# ── team_roster_table & team_slots ────────────────────────

	test "team_roster_table renders athlete rows and add button" do
		member = Membership.create!(
			person: people(:bob), club: @club, kind: :athlete,
			status: :active, joined_on: 1.month.ago.to_date
		)
		athlete = Assignment.create!(
			membership: member, team: @team, kind: :athlete,
			status: :active, starts_on: 1.month.ago.to_date, number: "9"
		)

		tbl = team_roster_table([ athlete ])
		assert tbl[:title].any? { |c| c[:kind] == :button }
		assert_equal 1, tbl[:rows].size
		assert_equal "9", tbl[:rows].first[:items].first[:value]
	end

	test "team_slots renders slot strings and court location" do
		@team.slots.delete_all
		@team.slots.create!(
			season: @season, location: locations(:home_court),
			wday: 1, start: "18:00", duration: 90
		)

		rows = team_slots
		assert_equal 3, rows.size # header + 1 slot + location row
		assert_equal :icon_label, rows.last.last[:kind]
	end

	# ── team_attendance_table ─────────────────────────────────

	test "team_attendance_table returns nil when team has no attendance data" do
		@team.assignments.delete_all
		assert_nil team_attendance_table
	end

	test "team_attendance_table renders athlete rows and team average footer when attendance exists" do
		member = Membership.create!(
			person: people(:bob), club: @club, kind: :athlete,
			status: :active, joined_on: 1.month.ago.to_date
		)
		Assignment.create!(
			membership: member, team: @team, kind: :athlete,
			status: :active, starts_on: 1.month.ago.to_date, number: "5"
		)
		Calendar::Event.create!(
			club: @club, team: @team, kind: :session,
			location: locations(:home_court),
			start_time: 2.days.ago, end_time: 2.days.ago + 1.hour
		)

		tbl = team_attendance_table
		assert_not_nil tbl
		assert_equal 2, tbl[:rows].size # 1 athlete + 1 average row
	end

	# ── team_targets_show ─────────────────────────────────────

	test "team_targets_show builds defense and offense target grid" do
		empty = { month: 0, aspect: 0, focus: 0, tgts: [] }
		@t_d_gen = @t_d_ind = @t_d_col = empty
		@t_o_gen = @t_o_ind = @t_o_col = empty

		rows = team_targets_show
		assert_equal 9, rows.size
	end

	private
		def current_user        = users(:admin_user)
		def date_string(date)   = date&.strftime("%Y/%m/%d").to_s
		def device              = @device
		def user_in_club?(club) = club == @club
end
