# test/sports/basketball_test.rb
require "test_helper"

class BasketballTest < ActiveSupport::TestCase
	fixtures :all

	# Fixtures (@club, @team, @sport, @location) live in setup — they're free.
	# Persisted records (match, assignment) are built lazily, so tests that
	# don't touch them don't create anything.
	setup do
		@club     = clubs(:mudclub)
		@team     = teams(:senior_a)
		@location = locations(:home_court)
	end

	# ---------------------------------------------------------------
	# Regression — Catalog resolution
	# ---------------------------------------------------------------

	test "basketball catalogs resolve labels from the sport.basketball scope" do
		I18n.with_locale(:en) do
			assert_equal "Full court",  Catalog::Basketball::CourtModes.val(:full)
			assert_equal "1x0",         Catalog::Basketball::DrillCategories.val(:one_v_zero)
			assert_equal "FIBA",        Catalog::Basketball::Rules.val(:fiba)
			assert_equal "First quarter", Catalog::Basketball::Periods.val(:q1)
			assert_equal "Points",      Catalog::Basketball::Statistics.val(:pts)
		end

		I18n.with_locale(:es) do
			assert_equal "Pista completa", Catalog::Basketball::CourtModes.val(:full)
			assert_equal "Puntos",         Catalog::Basketball::Statistics.val(:pts)
		end
	end

	test "every catalog in Catalog::Basketball is basketball-scoped" do
		Catalog::Basketball.constants(false).each do |cname|
			klass = Catalog::Basketball.const_get(cname)
			next unless klass.is_a?(Class) && klass < Catalog::Base

			assert_equal "sport.basketball", klass.catalog_domain,
									"#{klass} must inherit the basketball domain"
			assert klass.i18n_candidate_scopes.first.start_with?("sport.basketball."),
						"#{klass} first candidate must be sport.basketball.*"
		end
	end

	test "generic Sport catalogs remain sport-scoped" do
		assert_equal "sport",          Catalog::Sport::Base.catalog_domain
		refute_match(/\Abasketball/,   Catalog::Sport::CourtModes.i18n_scope)
		refute Catalog::Sport::CourtModes.catalog_domain.to_s.start_with?("sport.basketball"),
					"const_added on Basketball must not leak into Sport::*"
	end

	test "every CATALOGS key has a working accessor on Sport" do
		sport = Basketball.new
		sport.class::CATALOGS.each_key do |name|
			assert_respond_to sport, name, "Sport##{name} missing for CATALOGS[:#{name}]"
			assert_equal sport.class::CATALOGS[name], sport.public_send(name)
		end
	end

	test "basketball Periods and Rules inherit from the Sport base class" do
		assert Catalog::Basketball::Periods.ancestors.include?(Catalog::Sport::Periods),
			"Basketball::Periods must extend Sport::Periods for domain + category helpers"
		assert Catalog::Basketball::Rules.ancestors.include?(Catalog::Sport::Rules)
	end

	test "match_columns covers the usage: :match catalog set" do
		sport = Basketball.new
		column_keys = sport.match_columns.flat_map do |col|
			case col[:kind]
			when :stat then [ col[:key] ]
			when :pair then [ col[:made], col[:attempt] ]
			end
		end
		catalog_keys = sport.statistics.where(usage: :match)
											.reject { |e| e[:family] == :outings }
											.map(&:key)
		assert_equal catalog_keys.sort, column_keys.sort,
			"match_columns must declare exactly the usage: :match catalog entries"
	end

	# ---------------------------------------------------------------
	# Regression — icon resolution
	# ---------------------------------------------------------------

	test "basketball falls back to common for shared icons" do
		# symbol that exists only in common/icon.svg
		node = SymbolRegistry.fetch(namespace: "basketball", type: :icon, concept: "session")
		assert_equal "session.default", node["id"],
					       "basketball must inherit through sport → common"
	end

	test "basketball-only concepts resolve from the basketball namespace" do
			node = SymbolRegistry.fetch(namespace: "basketball", type: :object, concept: "shot")
			assert_equal "shot.default", node["id"],
					"basketball defines shot.default"
			assert_match(/\/basketball\//, node.document.url.to_s,
					"must resolve from basketball/object.svg, not missing.default")
	end

	# ---------------------------------------------------------------
	# Regression — parse_stats recursion
	# ---------------------------------------------------------------

	test "#parse_stats does not recurse (regression for removed super)" do
		assert_nothing_raised { basketball.parse_stats(match, {}) }
	end

	test "#parse_stats iterates only present athletes" do
		Calendar::Attendance.create!(event: match, assignment: assignment, status: :present)

		# Absent athlete (never marked present for this event)
		p2 = Person.create!(name: "Absent", surname: "Ath",
												birthday: 30.years.ago.to_date)
		m2 = Membership.create!(club: @club, person: p2, kind: :athlete,
														joined_on: Date.current, status: :active)
		a2 = Assignment.create!(membership: m2, team: @team, kind: :athlete,
														starts_on: Date.current, status: :active)

		stats = { "#{assignment.id}_0_3" => "2" }  # fta = 2
		basketball.parse_stats(match, stats)

		assert_equal 2, stats["#{assignment.id}_0_2"].to_i	# pta derived (id: 2)
		assert_equal 0, stats["#{assignment.id}_0_1"].to_i # pts = 0 (no shots made)
		assert_nil stats["#{a2.id}_0_2"]                    # absent untouched
	end

	# ---------------------------------------------------------------
	# Regression — show_shooting_data / self.stats
	# ---------------------------------------------------------------

	test "#athlete_stats_show returns one row per session_columns entry" do
		e     = persisted_session
		frags = e.presenter.athlete_stats_show(athlete_id: assignment.id)
		# 2 header rows + N pair rows (Total is show-mode so kept)
		assert_equal 2 + basketball.session_columns.size, frags.size
	end

	test "session_columns covers usage: :training pairs in the catalog" do
		b = basketball
		column_keys = b.session_columns.flat_map { |c| [ c[:made], c[:attempt] ] }.sort
		catalog_keys = b.statistics.where(usage: :training)
											.select { |e| %i[made attempt].include?(e[:kind]) }
											.map(&:key).sort
		assert_equal catalog_keys, column_keys,
			"session_columns must declare every :training-usage made/attempt pair"
	end

	# ---------------------------------------------------------------
	# Rule limits & period counts
	# ---------------------------------------------------------------

	test "limit_fields covers every branch of DEFAULT_LIMITS" do
		b = Basketball.new
		branches = b.limit_fields.map { |f| f[:path].first }.uniq.sort
		assert_equal %i[duration outings periods playing roster].sort, branches
	end

	test "rules_limits returns 3 header rows + one row per ruleset" do
		b = Basketball.new
		table = b.rules_limits
		assert_equal b.rules.enum.count + 3, table.size,
			"expected 3 header rows plus one per ruleset"
		assert_equal b.fld(:rules), table.first.first[:value]
	end

	test "rules_limits fiba row renders correct duration and count values" do
		b = Basketball.new
		row = b.rules_limits.find { |r| r.first[:value] == b.t_path(:rules, :values, :fiba) }
		# Order in limit_fields: periods_regular, duration_regular, periods_extra, duration_extra, ...
		assert_equal 4,  row[1][:value]   # 4 regular periods
		assert_equal 10, row[2][:value]   # 600s / 60 = 10 minutes
		assert_equal 10, row[3][:value]   # 10 extra periods (overtime limit)
		assert_equal 5,  row[4][:value]   # 300s / 60 = 5 minutes per OT
	end

	test "#match_periods is public (Sport delegates via public_send)" do
		u14 = basketball.rules.enum[:u14]
		assert_equal 4, basketball.match_periods(u14)

		three = basketball.rules.enum[:three]
		assert_equal 1, basketball.match_periods(three)
	end

	test "#match_outings returns nil for FIBA (no :outings config)" do
		assert_nil basketball.match_outings(basketball.rules.enum[:fiba])
	end

	test "#match_outings returns a config hash for U14" do
		outings = basketball.match_outings(basketball.rules.enum[:u14])
		assert outings
		assert_equal 4,  outings[:total]   # regular periods
		assert_equal 3,  outings[:first]   # first-quarters rule
		assert_equal 1,  outings[:min]
		assert_equal 2,  outings[:max]
	end

	# ---------------------------------------------------------------
	# outings_table
	# ---------------------------------------------------------------

	test "#roster_table uses outings for a U14 match" do
		event   = create_u14_match
		athlete = event.team.athletes.first
		Calendar::Attendance.create!(event:, assignment: athlete, status: :present)

		table = event.presenter.roster_table(edit: false)

		assert table
		assert_equal "outings", table[:controller]
		assert_equal 1, table[:rows].size
		assert_equal athlete.number.to_s, table[:rows].first[:items][0][:value]
	end

	# ---------------------------------------------------------------
	# shooting stats calculator — catalog-driven derivation
	# ---------------------------------------------------------------

	test "calculator derives fgm and fga from catalog components" do
		b = basketball
		{
			t2m: 5, t3m: 1,   # fgm = 5 + 1 = 6
			t2a: 9, t3a: 3    # fga = 9 + 3 = 12
		}.each do |concept, value|
			match.stats.create!(Stat.build_attrs(
				event_id: match.id, period: 0,
				concept: b.statistics.enum[concept],
				kind: :athlete, athlete_id: assignment.id, value: value
			))
		end
		stats = match.stats.reload.to_a

		Stat::Calculator.new(b).recompute(match.id, assignment.id, stats)

		fgm = match.stats.find_by(athlete_id: assignment.id,
															concept: b.statistics.enum[:fgm])
		fga = match.stats.find_by(athlete_id: assignment.id,
															concept: b.statistics.enum[:fga])
		assert_equal 6,  fgm.value
		assert_equal 12, fga.value
	end

	# ---------------------------------------------------------------
	# Localisation is wired properly
	# ---------------------------------------------------------------
	test "option_list returns localized pairs, not humanized keys" do
		I18n.with_locale(:en) do
			list = Catalog::Basketball::CourtModes.option_list
			assert_equal(
				[ [ "Full court",           :full ],
					[ "Offensive half court", :half_off ],
					[ "Defensive half court", :half_def ] ],
				list
			)
		end
	end

	test "presenter stats header uses catalog labels" do
		I18n.with_locale(:en) do
			head   = match.presenter.send(:match_stats_header)
			labels = head.map { |f| f[:value] }.compact

			assert_includes labels, "PTS"
			assert_includes labels, "REB"
		end
	end

	test "athlete_stats_form uses number_box cells for pair attempts" do
		e     = persisted_session
		frags = e.presenter.athlete_stats_form(athlete_id: assignment.id)
		boxes = frags.flatten.select { |f| f.is_a?(Hash) && f[:kind] == :number_box }
		assert_equal 8, boxes.size, # 4 editable pairs × made + attempt (Total is only: :show)
			"expected number_box per editable made/attempt cell"
	end

	test "stat_header labels made / attempt from core.stat" do
		I18n.with_locale(:en) do
			head   = persisted_session.presenter.send(:stat_header)
			labels = head.flatten.select { |f| f.is_a?(Hash) && f[:kind] == :top_cell }.map { |f| f[:value] }
			assert_includes labels, "M."
			assert_includes labels, "A."
		end
	end

	test "match s_label delegates to catalog val" do
		I18n.with_locale(:en) do
			pres = match.presenter
			assert_equal "PTS", pres.send(:s_label, :pts)
			assert_equal "Points", pres.send(:s_label, :pts, short: false)
		end
	end

	private

	def assignment
		@assignment ||= begin
			person     = Person.create!(name: "Ath", surname: "One",
																	birthday: 30.years.ago.to_date)
			membership = Membership.create!(club: @club, person: person,
																			kind: :athlete, joined_on: Date.current,
																			status: :active)
			Assignment.create!(membership: membership, team: @team,
												kind: :athlete, starts_on: Date.current,
												status: :active)
		end
	end

	def basketball
		@basketball ||= Sport.find_by(name: "basketball")&.specific ||
										Basketball.new(name: "basketball")
	end

	def match
		@match ||= Calendar::Event.create!(
			club: @club, team: @team, kind: :match,
			location: @location, start_time: Time.current
		)
	end

	def create_u14_match
		u14_rules_id = basketball.rules.enum[:u14]
		cat = Category.create!(age_group: "U14", sex: "mixed",
													min_years: 12, max_years: 14,
													rules: u14_rules_id, sport: @team.sport)
		u14 = Team.create!(club: @club, season: @team.season, category: cat,
											division: @team.division, sport: @team.sport,
											homecourt: @location, locked: false)

		p_m = Person.create!(name: "U14", surname: "Ath",
												birthday: 13.years.ago.to_date)
		m = Membership.create!(club: @club, person: p_m, kind: :athlete,
													joined_on: Date.current, status: :active)
		Assignment.create!(membership: m, team: u14, kind: :athlete,
											starts_on: Date.current, status: :active)

		Calendar::Event.create!(club: @club, team: u14, kind: :match,
									location: @location, start_time: Time.current)
	end

	# ---------------------------------------------------------------
	# match_score_fields — read-side key shape (regression)
	#
	# match_score returns { q1: {…}, q2: {…}, …, tot: {…} } — symbol keys
	# taken from the period catalog. match_score_fields iterates 1..t_pers
	# and must look up score[per] (:q1, :q2, …), not score[key] (1, 2, …).
	# Before the fix, every period rendered 0 in the edit form and in the
	# show view, while :tot rendered correctly — because the :tot lookup
	# already used the symbol key.
	# ---------------------------------------------------------------

	test "#match_score_fields reads period scores by catalog key (regression)" do
		b = basketball
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"ours_q1_1" => "13", "ours_q2_1" => "9",  "ours_q3_1" => "17", "ours_q4_1" => "12",
				"opps_q1_1" => "14", "opps_q2_1" => "10", "opps_q3_1" => "13", "opps_q4_1" => "12"
			}
		)

		head, home, away = [], [], []
		match.presenter.send(:match_score_fields, true, b.match_score(match.id), b.periods, 4,
										head, home, away, edit: true)

		{
			"ours_q1_1" => 13, "ours_q2_1" => 9,  "ours_q3_1" => 17, "ours_q4_1" => 12,
			"opps_q1_1" => 14, "opps_q2_1" => 10, "opps_q3_1" => 13, "opps_q4_1" => 12
		}.each do |key, expected|
			bucket = key.start_with?("ours") ? home : away
			cell   = bucket.find { |f| f[:key] == key }
			assert cell, "#{key} must appear in the form fields"
			assert_equal expected, cell[:value],
									"#{key} must show the persisted value (was 0 before the fix)"
		end
	end

	test "#match_score_fields surfaces OT on a tie in show mode" do
		b = basketball
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"ours_q1_1" => "10", "ours_q2_1" => "12", "ours_q3_1" => "9",  "ours_q4_1" => "11",
				"opps_q1_1" => "11", "opps_q2_1" => "10", "opps_q3_1" => "12", "opps_q4_1" => "9"
			}
		)

		head, home, away = [], [], []
		match.presenter.send(:match_score_fields, true, b.match_score(match.id), b.periods, 4,
										head, home, away, edit: true)

		# 4 regulation periods + 1 OT column, applied to header and both sides.
		assert_equal 5, head.size, "tied regulation must add an OT header cell"
		assert_equal 5, home.size, "tied regulation must add an OT cell for home"
		assert_equal 5, away.size, "tied regulation must add an OT cell for away"
	end

	test "#match_score_fields omits OT when regulation is not tied" do
		b = basketball
		b.update_stats(
			event_id: match.id,
			stats_data: {
				"ours_q1_1" => "10", "ours_q2_1" => "12", "ours_q3_1" => "9",  "ours_q4_1" => "15",
				"opps_q1_1" => "11", "opps_q2_1" => "10", "opps_q3_1" => "12", "opps_q4_1" => "9"
			}
		)

		score = b.match_score(match.id)

		head, home, away = [], [], []
		match.presenter.send(:match_score_fields, true, score, b.periods, 4,
												head, home, away, edit: false)

		assert_equal 4, head.size, "non-tied regulation must not add an OT header cell"
		assert_equal 4, home.size
		assert_equal 4, away.size
	end

	private
		def persisted_session
			@persisted_session ||= Calendar::Event.create!(
				club: @club, team: @team, kind: :training,
				location: @location, start_time: Time.current
			).specific
		end
end
