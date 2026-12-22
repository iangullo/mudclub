require "test_helper"

class Calendar::HolidayTest < ActiveSupport::TestCase
	def holiday(**attrs)           = build_holiday(**attrs).specific
	def persisted_holiday(**attrs) = holiday(**attrs).tap(&:save!)

	# ── symbol, title & to_s ──────────────────────────────────
	test "symbol resolves to holiday concept in sport namespace" do
		assert_equal({ concept: "holiday", options: { namespace: "sport" } }, holiday.symbol)
	end

	test "title includes name only when print: true and name is present" do
		I18n.with_locale(:en) do
			e = persisted_holiday(name: "Christmas")
			assert_equal e.kind_label, e.title(show: true)
			assert_equal "#{e.kind_label}: Christmas", e.title(show: true, print: true)

			unnamed = persisted_holiday(name: nil)
			assert_equal unnamed.kind_label, unnamed.title(show: true, print: true)
		end
	end

	test "to_s formats kind_label, name, and optional notice date" do
		e = persisted_holiday(name: "Easter", start_time: Time.zone.parse("2026-04-05 00:00"))
		assert_equal "#{e.kind_label}- Easter", e.to_s
		assert_equal "#{e.kind_label}- Easter (#{e.date_string})", e.to_s(style: "notice")
	end

	# ── apply_schedule ────────────────────────────────────────
	test "apply_schedule sets start_time on the requested date for club-wide holidays" do
		target_date = Date.new(2026, 8, 15)

		e = holiday(team: nil, club: clubs(:mudclub))
		e.prepare_defaults(start_date: target_date.to_s)

		assert_equal target_date.to_datetime.beginning_of_day, e.start_time
		assert_equal e.kind_label, e.name
	end

	test "apply_schedule sets start_time on the requested date for team holidays" do
		target_date = Date.new(2026, 8, 15)

		e = holiday(team: teams(:senior_a))
		e.prepare_defaults(start_date: target_date.to_s)

		assert_equal target_date.to_datetime.beginning_of_day, e.start_time
		assert_equal teams(:senior_a), e.team
	end

	# ── prepare & visibility ──────────────────────────────────
	test "Calendar::Event.prepare returns Calendar::Holiday for club-level holiday without team" do
		club        = clubs(:mudclub)
		target_date = Date.new(2026, 12, 25)

		e = Calendar::Event.prepare(club_id: club.id, kind: :holiday, start_date: target_date.to_s)

		assert_instance_of Calendar::Holiday, e
		assert_instance_of Calendar::Holiday::Presenter, e.presenter
		assert_nil e.team
		assert_equal club, e.club
		assert_equal target_date.to_datetime.beginning_of_day, e.start_time
	end

	test "display? is true for both club-wide and team-specific holidays" do
		assert holiday(team: nil, club: clubs(:mudclub)).display?
		assert holiday(team: teams(:senior_a)).display?
	end

	# ── unlink cascade on destroy ─────────────────────────────
	test "destroying a club-wide holiday deletes matching team holiday copies in that season" do
		club   = clubs(:mudclub)
		team   = teams(:senior_a)
		season = team.season
		date   = season.start_date.to_datetime + 10.days

		club_holiday = persisted_holiday(team: nil, club:, name: "Club Closure", start_time: date)
		team_copy    = persisted_holiday(team:, club:, name: "Club Closure", start_time: date)
		unrelated    = persisted_holiday(team:, club:, name: "Other Holiday", start_time: date)

		club_holiday.destroy!

		assert_nil Calendar::Event.find_by(id: team_copy.id)
		assert_not_nil Calendar::Event.find_by(id: unrelated.id)
	end
end
