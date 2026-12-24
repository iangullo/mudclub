# test/models/calendar/navigation_test.rb
require "test_helper"

class Calendar::NavigationTest < ActiveSupport::TestCase
	setup do
		@nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1),
			first_date: Date.new(2026, 1, 15),
			last_date:  Date.new(2026, 12, 20)
		)
	end

	# ─── initialization ─────────────────────────────

	test "normalizes start_date" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 17)
		)

		assert_equal Date.new(2026, 3, 1), nav.start_date
	end

	test "stores limits" do
		assert_equal Date.new(2026, 1, 15), @nav.first_date
		assert_equal Date.new(2026, 12, 20), @nav.last_date
	end

	# ─── allow_date? ────────────────────────────────

	test "allows dates inside range" do
		assert @nav.allow_date?(Date.new(2026, 6, 10))
	end

	test "allows boundary dates" do
		assert @nav.allow_date?(Date.new(2026, 1, 15))
		assert @nav.allow_date?(Date.new(2026, 12, 20))
	end

	test "rejects dates outside range" do
		refute @nav.allow_date?(Date.new(2026, 1, 14))
		refute @nav.allow_date?(Date.new(2026, 12, 21))
	end

	# ─── bounded checks ──────────────────────────────

	test "is bounded when both limits exist" do
		assert @nav.bounded?
	end

	test "is not bounded without limits" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1)
		)

		refute nav.bounded?
	end

	test "is not bounded with only first limit" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1),
			first_date: Date.new(2026, 1, 1)
		)

		refute nav.bounded?
	end

	test "is not bounded with only last limit" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1),
			last_date: Date.new(2026, 12, 31)
		)

		refute nav.bounded?
	end

	# ─── destinations ───────────────────────────────

	test "returns destinations for bounded navigation" do
		destinations = @nav.destinations

		assert_equal 12, destinations.size
		assert_equal Date.new(2026, 1, 1), destinations.first
		assert_equal Date.new(2026, 12, 1), destinations.last
	end

	test "returns no destinations for unbounded navigation" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1)
		)

		assert_empty nav.destinations
	end

	test "returns no destinations when only one bound exists" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1),
			first_date: Date.new(2026, 1, 1)
		)

		assert_empty nav.destinations
	end

	# ─── month navigation ───────────────────────────

	test "returns prev month" do
		assert_equal Date.new(2026, 2, 1), @nav.prev_month
	end

	test "returns next month" do
		assert_equal Date.new(2026, 4, 1), @nav.next_month
	end

	test "allows prev month when available" do
		assert @nav.prev?
	end

	test "allows next month when available" do
		assert @nav.next?
	end

	test "allows moving to the month containing the first date" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 2, 1),
			first_date: Date.new(2026, 1, 15)
		)

		assert nav.prev?
	end

	test "allows moving to the month containing the last date" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 11, 1),
			last_date: Date.new(2026, 12, 20)
		)

		assert nav.next?
	end

	test "blocks prev month in first month" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 1, 1),
			first_date: Date.new(2026, 1, 15)
		)

		refute nav.prev?
	end

	test "blocks next month in last month" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 12, 1),
			last_date: Date.new(2026, 12, 20)
		)

		refute nav.next?
	end

	# ─── month selection ─────────────────────────────

	test "returns available months for first year" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1),
			first_date: Date.new(2025, 10, 15),
			last_date:  Date.new(2026, 5, 20)
		)

		assert_equal(
			[
				Date.new(2025, 10, 1),
				Date.new(2025, 11, 1),
				Date.new(2025, 12, 1)
			],
			nav.months(2025)
		)
	end

	test "returns available months for last year" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1),
			first_date: Date.new(2025, 10, 15),
			last_date:  Date.new(2026, 5, 20)
		)

		assert_equal(
			[
				Date.new(2026, 1, 1),
				Date.new(2026, 2, 1),
				Date.new(2026, 3, 1),
				Date.new(2026, 4, 1),
				Date.new(2026, 5, 1)
			],
			nav.months(2026)
		)
	end

	test "returns all months for an unbounded year" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1)
		)

		assert_equal 12, nav.months.size
		assert_equal Date.new(2026, 1, 1), nav.months.first
		assert_equal Date.new(2026, 12, 1), nav.months.last
	end

	test "returns no months outside bounded range" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1),
			first_date: Date.new(2025, 10, 15),
			last_date:  Date.new(2026, 5, 20)
		)

		assert_empty nav.months(2024)
		assert_empty nav.months(2027)
	end

	# ─── year selection ──────────────────────────────

	test "returns available years as dates" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1),
			first_date: Date.new(2025, 10, 15),
			last_date:  Date.new(2027, 5, 20)
		)

		assert_equal(
			[
				Date.new(2025, 1, 1),
				Date.new(2026, 1, 1),
				Date.new(2027, 1, 1)
			],
			nav.years
		)
	end

	test "returns no years for unbounded navigation" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1)
		)

		assert_empty nav.years
	end

	# ─── unbounded navigation ───────────────────────

	test "has no limits when first and last dates are omitted" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1)
		)

		assert nav.allow_date?(Date.new(1900, 1, 1))
		assert nav.allow_date?(Date.new(2100, 1, 1))

		assert nav.prev?
		assert nav.next?
	end
end
