require "test_helper"

class CalendarComponent::WeekTest < ActiveSupport::TestCase
	setup do
		@club       = clubs(:mudclub)
		@team       = teams(:senior_a)
		@location   = locations(:home_court)

		@start_date = Date.new(2026, 9, 1)
		@dates      = (@start_date..@start_date + 6.days).to_a
	end

	def make_event(date)
		Calendar::Event.create!(
			club:       @club,
			team:       @team,
			location:   @location,
			kind:       :session,
			start_time: date + 18.hours,
			end_time:   date + 20.hours
		)
	end

	test "builds one day for every supplied date" do
		week = CalendarComponent::Week.new(
			dates: @dates,
			events: {},
			start_date: @start_date
		)

		assert_equal 7, week.size
		assert week.days.all? { |d| d.is_a?(CalendarComponent::Day) }
	end

	test "is empty when no dates are supplied" do
		week = CalendarComponent::Week.new(
			dates: [],
			events: {},
			start_date: @start_date
		)

		assert_predicate week, :empty?
	end

	test "delegates each" do
		week = CalendarComponent::Week.new(
			dates: @dates,
			events: {},
			start_date: @start_date
		)

		assert_equal @dates, week.map(&:date)
	end

	test "passes events to the corresponding day" do
		event = make_event(@dates[2])

		week = CalendarComponent::Week.new(
			dates: @dates,
			events: { @dates[2] => [ event ] },
			start_date: @start_date
		)

		assert_equal 1, week.days[2].events.size
		assert week.days[2].events.first.is_a?(CalendarComponent::EventButton)

		assert_predicate week.days[0], :empty?
		assert_predicate week.days[1], :empty?
	end

	test "builds create buttons when creation is allowed" do
		week = CalendarComponent::Week.new(
			dates: @dates,
			events: {},
			start_date: @start_date,
			owner: @team,
			create_url: "/events/new"
		)

		week.each do |day|
			assert_instance_of DropdownComponent, day.create_button
		end
	end

	test "suppresses create buttons for disallowed dates" do
		navigation = Struct.new(:allowed) do
			def allow_date?(date)
				allowed.include?(date)
			end
		end.new([ @dates[2], @dates[4] ])

		week = CalendarComponent::Week.new(
			dates: @dates,
			events: {},
			start_date: @start_date,
			owner: @team,
			create_url: "/events/new",
			navigation:
		)

		week.days.each_with_index do |day, i|
			if [ 2, 4 ].include?(i)
				assert_instance_of DropdownComponent, day.create_button
			else
				assert_nil day.create_button
			end
		end
	end

	test "does not build create buttons when no create url is supplied" do
		week = CalendarComponent::Week.new(
			dates: @dates,
			events: {},
			start_date: @start_date,
			owner: @team
		)

		assert week.all? { |day| day.create_button.nil? }
	end
end
