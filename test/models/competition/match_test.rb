require "test_helper"

class Competition::MatchTest < ActiveSupport::TestCase
	def match(**attrs) = build_match(**attrs).specific
	def persisted_match(**attrs) = match(**attrs).tap(&:save!)

	test "apply_schedule schedules one week after the previous match" do
		previous = persisted_match(start_time: Time.zone.parse("2026-03-01 18:00"))

		e = match
		e.prepare_defaults(start_date: "2026-03-08")
		assert_equal previous.start_time + 7.days, e.start_time
		assert_equal 120,      e.duration
		assert_equal team.homecourt_id, e.location_id
	end

	test "apply_schedule falls back to 16:00 when no previous match" do
		team.events.matches.delete_all

		e = match
		e.prepare_defaults(start_date: "2026-03-15")
		assert_equal 16, e.start_time.hour
	end

	test "apply_schedule bases next date on chronologically latest match, not insertion order" do
		team.events.matches.delete_all
		later_match   = persisted_match(start_time: Time.zone.parse("2026-03-15 18:00"))
		_earlier_match = persisted_match(start_time: Time.zone.parse("2026-03-01 18:00"))

		e = match
		e.prepare_defaults(start_date: "2026-03-22")
		assert_equal later_match.start_time + 7.days, e.start_time
	end

	test "symbol resolves to match concept in sport namespace" do
		sym = match.symbol
		assert_equal "match", sym[:concept]
		assert_equal team.sport.name, sym[:options][:namespace]
	end

	test "to_hash places home team first when home: true" do
		e = persisted_match(home: true, name: "Rival")
		e.team.update!(homecourt: location)
		h = e.to_hash
		assert_equal e.team.to_s, h[:home_t]
		assert_equal e.name,      h[:away_t]
	end

	test "to_hash places home team first when home: false" do
		e = persisted_match(home: false, name: "Rival")
		h = e.to_hash
		assert_equal e.name,      h[:home_t]
		assert_equal e.team.to_s, h[:away_t]
	end

	test "total_score reads via sport.match_score" do
		e = persisted_match
		Stat::Writer.new(team.sport.specific).update_stat(
			event_id: e.id, period: 1, concept: :pts, kind: :team, value: 42
		)
		assert_equal 42, e.total_score[:ours][:points]
	end

	test "match does not expose training associations" do
		refute Competition::Match.reflect_on_association(:tasks)
		refute Competition::Match.reflect_on_association(:targets)
		refute Competition::Match.reflect_on_association(:session_targets)
	end
end
