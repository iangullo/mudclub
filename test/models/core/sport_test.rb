require "test_helper"

class SportTest < ActiveSupport::TestCase
	# Fixtures (@club, @team, @sport, @location) live in setup — they're free.
	# Persisted records (match, assignment) are built lazily, so tests that
	# don't touch them don't create anything.
	setup do
		@club     = clubs(:mudclub)
		@team     = teams(:senior_a)
		@sport    = sports(:basketball)
		@location = locations(:home_court)
	end

	def assignment
		@assignment ||= begin
			person     = Person.create!(name: "Ath", surname: "One", birthday: 30.years.ago.to_date)
			membership = Membership.create!(club: @club, person: person,
																			kind: :athlete, joined_on: Date.current, status: :active)
			Assignment.create!(membership: membership, team: @team,
												kind: :athlete, starts_on: Date.current, status: :active)
		end
	end

	def match
		@match ||= Calendar::Event.create!(
			club: @club, team: @team, kind: :match,
			location: @location, start_time: Time.current
		)
	end

	# ─── Delegation & catalog lookups (original) ────────────────────────

	test "#delegate_to_specific raises when self IS the specific" do
		sport = Basketball.new(name: "basketball")
		assert_raises(NotImplementedError) do
			sport.send(:delegate_to_specific, :parse_stats, nil, {})
		end
	end

	test "#concept_id handles all input types" do
		b = Stat::Writer.new(Basketball.new)
		assert_equal 25, b.send(:concept_id, 25)
		assert_equal 25, b.send(:concept_id, :q1)
		assert_equal 25, b.send(:concept_id, "25")
		assert_equal 25, b.send(:concept_id, "q1")
		assert_equal 1,  b.send(:concept_id, "pts")
	end

	# ─── Stat persistence (original) ────────────────────────────────────

	test "#update_stat creates a team stat when kind is :team" do
		Basketball.new.update_stat(event_id: match.id, period: 0, concept: :q1,
															kind: :team, value: 12)
		stat = match.stats.find_by(kind: "team", concept: 25)
		assert_equal 12, stat.value
	end

	test "#update_stat creates an athlete stat when kind is :athlete" do
		Basketball.new.update_stat(event_id: match.id, period: 0, concept: :pts,
															kind: :athlete, athlete_id: assignment.id, value: 7)
		stat = match.stats.find_by(athlete_id: assignment.id, concept: 1)
		assert_equal 7, stat.value
	end

	test "#update_stats iterates a UUID-keyed hash" do
		Basketball.new.update_stats(
			event_id: match.id,
			stats_data: {
				"#{assignment.id}_0_3" => "2",
				"#{assignment.id}_0_4" => "1"
			}
		)
		assert_equal 2, match.stats.find_by(athlete_id: assignment.id, concept: 3).value
		assert_equal 1, match.stats.find_by(athlete_id: assignment.id, concept: 4).value
	end

	test "#update_stats handles ActionController::Parameters" do
		params = ActionController::Parameters.new("#{assignment.id}_0_3" => "4")
		Basketball.new.update_stats(event_id: match.id, stats_data: params)
		assert_equal 4, match.stats.find_by(athlete_id: assignment.id, concept: 3).value
	end

	# ─── Match score (original) ─────────────────────────────────────────

	test "#match_score reads team & rival rows correctly" do
		b  = Basketball.new
		q1 = b.periods.enum[:q1]

		b.update_stat(event_id: match.id, period: q1, concept: 1, kind: :team,  value: 30)
		b.update_stat(event_id: match.id, period: q1, concept: 1, kind: :rival, value: 25)

		score = b.match_score(match.id)

		assert_equal 30, score.dig(:q1, :ours)
		assert_equal 25, score.dig(:q1, :opps)
		assert_equal 30, score.dig(:tot, :ours)
		assert_equal 25, score.dig(:tot, :opps)
	end

	# ─── HasSettings integration ────────────────────────────────────────
	# Sport includes HasSettings but NOT HasModules — proving the storage
	# contract works on a model with no module layer.

	test "settings are symbol-keyed on read" do
		@sport.update_columns(settings: { "scoring" => { "points" => "goals" } })
		assert_equal "goals", @sport.settings[:scoring][:points]
		assert_nil @sport.settings["scoring"], "reads must be symbol-keyed"
	end

	test "settings applies sport-specific defaults when column is nil" do
			@sport.update_columns(settings: nil)
			basketball = Sport.find(@sport.id).specific
			assert_equal :pts, basketball.scoring[:points]
			assert basketball.limits.any?
	end

	test "update_settings! preserves unrelated keys" do
		@sport.update_settings!(scoring: { sets: 4 })
		@sport.update_settings!(limits:  { max_subs: 3 })
		@sport.reload
		assert_equal({ sets: 4 },     @sport.settings[:scoring])
		assert_equal({ max_subs: 3 }, @sport.settings[:limits])
	end

	# ─── scoring ────────────────────────────────────────────────────────
	# Regression guard: `scoring` symbolizes :points so it can be used as a
	# catalog enum key, and memoizes per instance so match pages don't
	# re-parse settings on every render.

	test "scoring returns empty structure when unset" do
		@sport.update_columns(settings: {})
		assert_equal({ points: nil, sets: nil }, @sport.scoring)
	end

	test "scoring symbolizes points for enum lookup" do
		@sport.update_columns(settings: { "scoring" => { "points" => "goals", "sets" => 3 } })
		result = @sport.scoring
		assert_equal :goals, result[:points]
		assert_equal 3,      result[:sets]
	end

	test "scoring is memoized per instance" do
		@sport.update_columns(settings: { "scoring" => { "points" => "goals" } })
		first = @sport.scoring

		@sport.update_columns(settings: { "scoring" => { "points" => "tries" } })
		assert_equal first, @sport.scoring
		assert_equal :goals, @sport.scoring[:points],
			"second read must return the memoized value, not re-parse settings"
	end

	# ─── limits ─────────────────────────────────────────────────────────

	test "limits returns empty hash when unset" do
		@sport.update_columns(settings: {})
		assert_equal({}, @sport.limits)
	end

	test "limits_for returns nil for unknown rules" do
		@sport.update_columns(settings: {})
		assert_nil @sport.limits_for(:nonexistent)
	end

	test "limits_for resolves symbol keys" do
		@sport.update_columns(settings: { "limits" => { "subs" => { "max" => 5 } } })
		assert_equal({ max: 5 }, @sport.limits_for(:subs))
	end

	test "limits_for resolves string keys via to_sym" do
		@sport.update_columns(settings: { "limits" => { "subs" => { "max" => 5 } } })
		assert_equal({ max: 5 }, @sport.limits_for("subs"))
	end

	# ─── time_string (pure function) ────────────────────────────────────

	test "time_string formats zero" do
		assert_equal '0"', @sport.time_string(0)
	end

	test "time_string formats seconds only" do
		assert_equal '45"', @sport.time_string(45)
	end

	test "time_string formats minutes and seconds" do
		assert_equal %q(1'30"), @sport.time_string(90)
	end

	test "time_string formats whole hours" do
		assert_equal '1º0"', @sport.time_string(3600)
	end

	test "time_string formats hours, minutes, seconds" do
		assert_equal %q(1º2'5"), @sport.time_string(3725)
	end

	# ─── catalog-backed (needs a specific class, not the Sport record) ──
	# These use Basketball.new because generic_settings reads CATALOGS from
	# the specific class, and calling it on @sport would require a matching
	# Basketball row in the DB (see Sport#specific_instance).

	test "generic_settings returns the expected top-level keys" do
		settings = Basketball.new.generic_settings
		assert_equal %i[rules periods stats scoring limits].sort, settings.keys.sort
	end

	test "generic_settings seeds empty scoring and limits" do
		settings = Basketball.new.generic_settings
		assert_equal({}, settings[:scoring])
		assert_equal({}, settings[:limits])
	end

	# ─── Form-shaped stat payloads (regression: 2026-11 PATCH 500) ─────
	#
	# EventsController#check_stats hands `params[:event][:stats_attributes]["0"]`
	# straight to Sport#update_stats. That hash mixes:
	#   * metadata ("home", "name")
	#   * period scores keyed by *symbol names* from the catalog ("ours_q1_1")
	#   * athlete stats keyed by "<uuid>_<period>_<concept>"
	#
	# Before the fix, "q1".."ot" were not resolved through the catalog, so every
	# score wrote to period 0, and "opps" fell through translate_player_id as
	# pid==0 → :team. That produced the unique violation on idx_stats_unique_team_rival
	# and collapsed every period into one row.
	#
	# These tests lock the *resolved* behaviour in.

	test "Stat::Key.parse resolves period symbols through the catalog" do
		b = Basketball.new
		assert_equal [ "ours", 1, "1" ], Stat::Key.parse(b, "ours_q1_1")
		assert_equal [ "ours", 7, "1" ], Stat::Key.parse(b, "ours_ot_1")
		assert_equal [ "ours", 0, "1" ], Stat::Key.parse(b, "ours_tot_1")
		assert_equal [ "ours", 3, "1" ], Stat::Key.parse(b, "ours_3_1")
	end

	test "Stat::Key.parse rejects metadata and unknown periods" do
		b = Basketball.new
		assert_nil Stat::Key.parse(b, "home")
		assert_nil Stat::Key.parse(b, "name")
		assert_nil Stat::Key.parse(b, "ours_bogus_1")
	end

	test "Stat::Key.parse accepts legacy 2-part keys (deprecated)" do
		b = Basketball.new
		assert_equal [ "ours", 1, "q1" ],  Stat::Key.parse(b, "ours_q1")
		assert_equal [ "ours", 0, "pts" ], Stat::Key.parse(b, "ours_pts")
	end

	test "resolve_stat_owner maps ours/opps to team/rival" do
		b = Stat::Writer.new(Basketball.new)
		assert_equal [ :team,  nil ], b.send(:resolve_stat_owner, "ours", match.id)
		assert_equal [ :rival, nil ], b.send(:resolve_stat_owner, "opps", match.id)
	end

	test "resolve_stat_owner passes UUID owners through as :athlete" do
		b = Stat::Writer.new(Basketball.new)
		uuid = assignment.id
		assert_equal [ :athlete, uuid ], b.send(:resolve_stat_owner, uuid, match.id)
	end

	test "update_stats writes period scores to distinct (period, kind) rows" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"ours_q1_1"  => "13", "ours_q2_1"  => "9",
				"opps_q1_1"  => "14", "opps_q2_1"  => "10",
				"ours_ot_1"  => "4",  "opps_ot_1"  => "6",
				"ours_tot_1" => "26", "opps_tot_1" => "30"
			}
		)

		{
			[ 1, :team ] => 13, [ 2, :team ] => 9,  [ 7, :team ] => 4,  [ 0, :team ] => 26,
			[ 1, :rival ] => 14, [ 2, :rival ] => 10, [ 7, :rival ] => 6,  [ 0, :rival ] => 30
		}.each do |(period, kind), expected|
			stat = match.stats.find_by(period:, kind: kind.to_s)
			assert stat, "expected a #{kind} stat at period #{period}"
			assert_equal expected, stat.value
		end
	end

	test "update_stats never maps away scores to :team" do
		b = Basketball.new
		b.update_stats(event_id: match.id, stats_data: { "opps_q1_1" => "14" })

		assert_equal 14, match.stats.find_by(kind: "rival", period: 1).value
		assert_nil match.stats.find_by(kind: "team",  period: 1),
											"opps_* must not land on kind: :team"
	end

	test "update_stats drops blank values and skips metadata" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"home"      => "true",
				"name"      => "Rival",
				"ours_q1_1" => "",
				"ours_q2_1" => "7"
			}
		)

		assert_nil      match.stats.find_by(period: 1),
										"blank period must not write a row"
		assert_equal 7, match.stats.find_by(period: 2, kind: "team").value,
										"the submitted period score is written as-is"
		assert_equal 7, match.stats.find_by(period: 0, kind: "team").value,
										"the derived team total is written automatically"
		assert_equal 2, match.stats.count,
										"only the period score and its derived total should exist"
	end

	test "update_stats recomputes team total and clears a blank rival" do
		b = Basketball.new
		b.update_stat(event_id: match.id, period: 0, concept: :pts, kind: :team,  value: 99)
		b.update_stat(event_id: match.id, period: 0, concept: :pts, kind: :rival, value: 88)

		b.update_stats(
			event_id: match.id,
			stats_data: {
				"ours_q1_1"  => "10", "ours_q2_1"  => "12",
				"ours_tot_1" => "",   "opps_tot_1" => ""
			}
		)

		assert_equal 22, match.stats.find_by(period: 0, kind: "team").value,
							"period-sum (22) must replace the stale 99"
		assert_nil       match.stats.find_by(period: 0, kind: "rival"),
							"no periods + blank total ⇒ rival row destroyed"
	end

	test "update_stats overwrites a manual total with the sum of periods" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"ours_q1_1"  => "10", "ours_tot_1"  => "51",
				"opps_q1_1"  => "11", "opps_tot_1"  => "53"
			}
		)

		assert_equal 10, match.stats.find_by(period: 0, kind: "team").value,
							"period sum (10) must replace the manual 51"
		assert_equal 11, match.stats.find_by(period: 0, kind: "rival").value,
							"period sum (11) must replace the manual 53"
	end

	test "form payload round-trips through match_score" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"home"       => "true",
				"ours_q1_1"  => "13", "ours_q2_1"  => "9",  "ours_q3_1"  => "17", "ours_q4_1"  => "12",
				"ours_ot_1"  => "0",  "ours_tot_1" => "51",
				"opps_q1_1"  => "14", "opps_q2_1"  => "10", "opps_q3_1"  => "13", "opps_q4_1"  => "12",
				"opps_ot_1"  => "0",  "opps_tot_1" => "53"
			}
		)

		score = b.match_score(match.id)

		assert_equal({ ours: 13, opps: 14 }, score[:q1])
		assert_equal({ ours:  9, opps: 10 }, score[:q2])
		assert_equal({ ours: 17, opps: 13 }, score[:q3])
		assert_equal({ ours: 12, opps: 12 }, score[:q4])
		assert_equal({ ours: 51, opps: 49 }, score[:tot],
								":tot must reflect period sums, not the manual 51 / 53")
	end

	test "match_score falls back to computed total when no tot rows exist" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"ours_q1_1" => "10", "ours_q2_1" => "12",
				"opps_q1_1" => "8",  "opps_q2_1" => "14"
			}
		)

		score = b.match_score(match.id)
		assert_equal({ ours: 22, opps: 22 }, score[:tot],
								"with no persisted total, :tot must be the sum of periods")
	end

	# ─── Per-concept team totals ────────────────────────────────────────
	#
	# Every athlete concept present in the submission gets a team total
	# row at (period: 0, kind: :team, concept: <id>). The scoring concept
	# additionally folds in the period score. Non-scoring concepts (fouls,
	# rebounds, shot attempts, …) are the athlete sum only.

	test "update_stats writes team totals for every athlete concept" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"#{assignment.id}_0_17" => "4",  # rebounds
				"#{assignment.id}_0_18" => "6",  # assists
				"#{assignment.id}_0_23" => "3"   # fouls
			}
		)

		{ 17 => 4, 18 => 6, 23 => 3 }.each do |concept, expected|
			stat = match.stats.find_by(period: 0, kind: "team", concept:)
			assert stat, "expected a team total for concept #{concept}"
			assert_equal expected, stat.value
		end
	end

	test "update_stats sums a concept across all athletes in the form" do
		p2 = Person.create!(name: "Ath", surname: "Two", birthday: 30.years.ago.to_date)
		m2 = Membership.create!(club: @club, person: p2, kind: :athlete,
														joined_on: Date.current, status: :active)
		a2 = Assignment.create!(membership: m2, team: @team, kind: :athlete,
														starts_on: Date.current, status: :active)

		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"#{assignment.id}_0_17" => "5",  # rebounds
				"#{a2.id}_0_17"          => "7",
				"#{assignment.id}_0_23" => "2",  # fouls
				"#{a2.id}_0_23"          => "4"
			}
		)

		assert_equal 12, match.stats.find_by(period: 0, kind: "team", concept: 17).value
		assert_equal 6, match.stats.find_by(period: 0, kind: "team", concept: 23).value
	end

	test "update_stats writes 0 when an athlete concept sums to zero" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: { "#{assignment.id}_0_23" => "0" }
		)

		stat = match.stats.find_by(period: 0, kind: "team", concept: 23)
		assert stat, "a zero-valued concept still gets a team total row"
		assert_equal 0, stat.value
	end

	test "team scoring total folds period scores AND athlete scoring" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"ours_q1_1"             => "10",
				"ours_q2_1"             => "12",
				"#{assignment.id}_0_1" => "8",   # scoring concept contribution
				"ours_tot_1"            => ""     # blank — will be derived
			}
		)

		assert_equal 30, match.stats.find_by(period: 0, kind: "team", concept: 1).value,
							"team score = period sum + athlete sum (10 + 12 + 8)"
	end

	test "non-scoring concepts are independent of period scores" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"ours_q1_1"             => "10",    # scoring, applies only to concept 1
				"#{assignment.id}_0_17" => "5"     # rebounds
			}
		)

		assert_equal 10, match.stats.find_by(period: 0, kind: "team", concept:  1).value
		assert_equal 5, match.stats.find_by(period: 0, kind: "team", concept: 17).value
	end

	test "editing an athlete's fouls updates the team foul total" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: { "#{assignment.id}_0_23" => "5" }
		)
		assert_equal 5, match.stats.find_by(period: 0, kind: "team", concept: 23).value

		b.update_stats(
			event_id: match.id,
			stats_data: { "#{assignment.id}_0_23" => "2" }
		)
		assert_equal 2, match.stats.find_by(period: 0, kind: "team", concept: 23).value
	end

	test "zero-sum scoring with positive manual total keeps the manual value" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"#{assignment.id}_0_1" => "0",
				"ours_tot_1"            => "100"
			}
		)

		assert_equal 100, match.stats.find_by(period: 0, kind: "team", concept: 1).value
	end

	test "rival scoring still respects the totals-only workflow" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: { "opps_tot_1" => "88" }
		)

		assert_equal 88, match.stats.find_by(period: 0, kind: "rival", concept: 1).value
	end

	test "rival non-scoring concepts are never touched by athlete entries" do
		b = Basketball.new
		b.update_stats(
			event_id: match.id,
			stats_data: { "#{assignment.id}_0_23" => "7" }
		)

		assert_nil match.stats.find_by(period: 0, kind: "rival", concept: 23),
							"athlete fouls must not create a rival foul total"
	end

	# ─── specific_or_self ───────────────────────────────────────────────

	test "specific_or_self returns the specific subclass" do
		assert_instance_of Basketball, @sport.specific_or_self
		assert_equal @sport.id, @sport.specific_or_self.id
	end

	test "specific_or_self falls back to self when no subclass is registered" do
		orphan = Sport.create!(name: "quidditch")
		assert_equal orphan,  orphan.specific_or_self
		assert_instance_of Sport, orphan.specific_or_self
	end

	test "specific_or_self is idempotent on an already-specific instance" do
		b = Basketball.new(name: "basketball")
		assert_same b, b.specific_or_self,
			"calling on an already-specific instance must return self unchanged"
	end

	test "specific raises while specific_or_self does not" do
		orphan = Sport.create!(name: "quidditch")
		assert_raises(NameError) { orphan.specific }
		assert_nothing_raised    { orphan.specific_or_self }
	end

	test "specific_or_self preserves persisted attributes through the cast" do
		@sport.update_columns(settings: { "scoring" => { "points" => "goals" } })

		casted = @sport.specific_or_self

		# Identity — becomes() must not lose the row.
		assert_equal @sport.id, casted.id

		# Persisted attribute — becomes() copies @attributes, so the raw JSONB
		# must survive verbatim. read_attribute deliberately bypasses the
		# HasSettings symbolisation, so this compares exactly what the DB holds.
		assert_equal @sport.read_attribute(:settings),
								casted.read_attribute(:settings),
								"becomes() must preserve the persisted settings row verbatim"

		# Sanity check on the raw shape — documents that the column is
		# string-keyed JSONB (HasSettings symbolises this on read).
		assert_equal({ "scoring" => { "points" => "goals" } },
								casted.read_attribute(:settings))

		# Behaviour — the specific subclass is live on the cast instance and
		# its symbolised, enriched reader works immediately.
		assert_equal :goals, casted.scoring[:points],
								"the subclass's symbol-mapped scoring is available immediately"
	end
end
