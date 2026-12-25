# test/components/calendar_component/header_test.rb
# =================================================
require "test_helper"

class CalendarComponent::HeaderTest < ActiveSupport::TestCase
	include ViewComponent::TestHelpers

	class NavigationStub
		attr_reader :destinations

		def initialize(prev: nil, next_: nil, bounded: false, destinations: [])
			@prev         = prev
			@next         = next_
			@bounded      = bounded
			@destinations = destinations
		end

		def prev?       = @prev.present?
		def next?       = @next.present?
		def prev_month  = @prev
		def next_month  = @next
		def bounded?    = @bounded
	end

	setup do
		@start = Date.new(2026, 5, 1)
		@anchor = "/clubs/1/teams/2/events"
	end

	def build_header(navigation: nil, rdx: nil)
		CalendarComponent::Header.new(
			start_date: @start,
			navigation: navigation,
			anchor: @anchor,
			rdx: rdx
		)
	end

	# ─── title ──────────────────────────────────────

	test "builds month title" do
		I18n.with_locale(:en) do
			header = build_header
			assert_equal "May 2026", header.title
		end
	end

	# ─── weekdays ───────────────────────────────────

	test "returns seven weekday names" do
		header = build_header

		assert_equal(
			Calendar::I18n.val(:daynames_short)[1..7],
			header.weekdays
		)
	end

	# ─── previous button ────────────────────────────

	test "builds previous button when navigation allows" do
		nav = NavigationStub.new(prev: @start.prev_month)

		assert build_header(navigation: nav).back_button
	end

	test "does not build previous button when unavailable" do
		nav = NavigationStub.new

		assert_nil build_header(navigation: nav).back_button
	end

	# ─── next button ────────────────────────────────

	test "builds next button when navigation allows" do
		nav = NavigationStub.new(next_: @start.next_month)

		assert build_header(navigation: nav).next_button
	end

	test "does not build next button when unavailable" do
		nav = NavigationStub.new

		assert_nil build_header(navigation: nav).next_button
	end

	# ─── navigator ──────────────────────────────────

	test "does not build navigator when unbounded" do
		nav = NavigationStub.new

		assert_nil build_header(navigation: nav).navigator
	end

	test "builds navigator when bounded" do
		nav = NavigationStub.new(
			bounded: true,
			destinations: [
				@start.prev_month,
				@start,
				@start.next_month
			]
		)

		assert_instance_of DropdownComponent,
											build_header(navigation: nav).navigator
	end

	# ─── default navigation ─────────────────────────

	test "uses adjacent calendar months without navigation" do
		header = build_header

		assert header.back_button
		assert header.next_button
	end

	# ─── rdx propagation ────────────────────────────

	test "navigation urls preserve rdx parameter" do
		nav = NavigationStub.new(prev: @start.prev_month)

		html =
			render_inline(
				build_header(
					navigation: nav,
					rdx: "calendar"
				).back_button
			).to_html

		assert_includes html, "rdx=calendar"
	end
end
