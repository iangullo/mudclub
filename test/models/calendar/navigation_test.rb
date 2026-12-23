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

	# ─── month navigation ───────────────────────────

	test "returns previous month" do
		assert_equal Date.new(2026, 2, 1), @nav.previous_month
	end

	test "returns next month" do
		assert_equal Date.new(2026, 4, 1), @nav.next_month
	end

	test "allows previous month when available" do
		assert @nav.previous?
	end

	test "allows next month when available" do
		assert @nav.next?
	end

	test "allows moving to the month containing the first date" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 2, 1),
			first_date: Date.new(2026, 1, 15)
		)

		assert nav.previous?
	end

	test "allows moving to the month containing the last date" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 11, 1),
			last_date: Date.new(2026, 12, 20)
		)

		assert nav.next?
	end

	test "blocks previous month in first month" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 1, 1),
			first_date: Date.new(2026, 1, 15)
		)

		refute nav.previous?
	end

	test "blocks next month in last month" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 12, 1),
			last_date: Date.new(2026, 12, 20)
		)

		refute nav.next?
	end

	# ─── unbounded navigation ───────────────────────

	test "has no limits when first and last dates are omitted" do
		nav = Calendar::Navigation.new(
			start_date: Date.new(2026, 3, 1)
		)

		assert nav.allow_date?(Date.new(1900, 1, 1))
		assert nav.allow_date?(Date.new(2100, 1, 1))

		assert nav.previous?
		assert nav.next?
	end
end
