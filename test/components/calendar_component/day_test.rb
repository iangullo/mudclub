# test/components/calendar_component/day_test.rb
require "test_helper"

class CalendarComponent::DayTest < ActiveSupport::TestCase
	setup do
		@club      = clubs(:mudclub)
		@team      = teams(:senior_a)
		@location  = locations(:home_court)

		@start_date = Date.new(2026, 9, 1)
		@date       = Date.new(2026, 9, 10)
		@other_date = Date.new(2026, 10, 2)
	end

	def make_event(kind: :session)
		Calendar::Event.create!(
			club:       @club,
			team:       @team,
			location:   @location,
			kind:,
			start_time: @date + 18.hours,
			end_time:   @date + 20.hours
		)
	end

	test "exposes the day number" do
		day = CalendarComponent::Day.new(
			date: @date,
			events: [],
			start_date: @start_date
		)

		assert_equal 10, day.day
	end

	test "knows when the date belongs to the displayed month" do
		day = CalendarComponent::Day.new(
			date: @date,
			events: [],
			start_date: @start_date
		)

		assert_predicate day, :current?
	end

	test "knows when the date belongs to another month" do
		day = CalendarComponent::Day.new(
			date: @other_date,
			events: [],
			start_date: @start_date
		)

		assert_not day.current?
	end

	test "uses current css for current month" do
		day = CalendarComponent::Day.new(
			date: @date,
			events: [],
			start_date: @start_date
		)

		assert_equal CalendarComponent::Day::DAY_CLASSES[:current], day.css
	end

	test "uses other css outside the current month" do
		day = CalendarComponent::Day.new(
			date: @other_date,
			events: [],
			start_date: @start_date
		)

		assert_equal CalendarComponent::Day::DAY_CLASSES[:other], day.css
	end

	test "is empty when there are no events" do
		day = CalendarComponent::Day.new(
			date: @date,
			events: [],
			start_date: @start_date
		)

		assert_predicate day, :empty?
	end

	test "is not empty when events exist" do
		day = CalendarComponent::Day.new(
			date: @date,
			events: [ make_event ],
			start_date: @start_date
		)

		assert_not day.empty?
	end

	test "wraps events as EventButtons" do
		day = CalendarComponent::Day.new(
			date: @date,
			events: [ make_event, make_event(kind: :holiday) ],
			start_date: @start_date
		)

		assert_equal 2, day.events.size
		assert day.events.all? { |e| e.is_a?(CalendarComponent::EventButton) }
	end

	test "does not build a create button when events exist" do
		day = CalendarComponent::Day.new(
			date: @date,
			events: [ make_event ],
			start_date: @start_date,
			owner: @team,
			create_url: "/events/new"
		)

		assert_nil day.create_button
	end

	test "does not build a create button without create url" do
		day = CalendarComponent::Day.new(
			date: @date,
			events: [],
			start_date: @start_date,
			owner: @team
		)

		assert_nil day.create_button
	end

	test "builds a club create button for an empty day" do
		day = CalendarComponent::Day.new(
			date: @date,
			events: [],
			start_date: @start_date,
			owner: @club,
			create_url: "/events/new"
		)

		assert_instance_of ButtonComponent, day.create_button
	end

	test "builds a team dropdown for an empty day" do
		day = CalendarComponent::Day.new(
			date: @date,
			events: [],
			start_date: @start_date,
			owner: @team,
			create_url: "/events/new"
		)

		assert_instance_of DropdownComponent, day.create_button
	end

	test "does not build a create button for unsupported owners" do
		day = CalendarComponent::Day.new(
			date: @date,
			events: [],
			start_date: @start_date,
			owner: Object.new,
			create_url: "/events/new"
		)

		assert_nil day.create_button
	end
end
