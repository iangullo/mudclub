require "test_helper"

class ScheduleTest < ActiveSupport::TestCase
	setup do
		@club     = clubs(:mudclub)
		@season   = seasons(:current)
		@team     = teams(:u18_male)
		@location = locations(:home_court)

		@event = Calendar::Event.create!(
			club: @club,
			team: @team,
			location: @location,
			kind: :training,
			start_time: 1.day.from_now.change(hour: 18),
			end_time:   1.day.from_now.change(hour: 20)
		)
		@slot = Calendar::Slot.create!(
			season: @season,
			team: @team,
			location: @location,
			wday: 1,
			start: Time.zone.parse("2000-01-03 18:00"),
			duration: 90
		)
	end

	# ---------------------------------------------------------
	# Seasons
	# ---------------------------------------------------------

	test ".current_season returns current season" do
		travel_to Date.new(2026, 10, 15) do
			assert_equal @season, Calendar::Schedule.current_season
		end
	end

	test ".season returns season for date" do
		assert_equal @season, Calendar::Schedule.season(Date.new(2026, 10, 15))
	end

	# ---------------------------------------------------------
	# Events
	# ---------------------------------------------------------

	test ".events filters by team" do
		assert_includes Calendar::Schedule.events(team: @team), @event
	end

	test ".today returns today's events" do
		travel_to @event.start_time do
			assert_includes Calendar::Schedule.today, @event
		end
	end

	test ".upcoming returns first future event" do
		travel_to(@event.start_time - 1.hour) do
			assert_equal @event, Calendar::Schedule.upcoming
		end
	end

	test ".overlaps detects team conflict" do
		conflicts = Calendar::Schedule.overlaps(
			start_time: @event.start_time,
			end_time:   @event.end_time,
			team:       @team
		)

		assert_includes conflicts, @event
	end

	test ".overlaps detects location conflict" do
		conflicts = Calendar::Schedule.overlaps(
			start_time: @event.start_time,
			end_time:   @event.end_time,
			location:   @location
		)

		assert_includes conflicts, @event
	end

	test ".overlaps excludes supplied event" do
		conflicts = Calendar::Schedule.overlaps(
			start_time: @event.start_time,
			end_time:   @event.end_time,
			team:       @team,
			except:     @event
		)

		assert_empty conflicts
	end

	test ".overlaps returns empty when free" do
		conflicts = Calendar::Schedule.overlaps(
			start_time: @event.end_time + 2.hours,
			end_time:   @event.end_time + 3.hours,
			team:       @team
		)

		assert_empty conflicts
	end

	# ---------------------------------------------------------
	# Slots
	# ---------------------------------------------------------

	test ".slots filters by team" do
		assert_includes Calendar::Schedule.slots(team: @team), @slot
	end

	# ---------------------------------------------------------
	# Agenda
	# ---------------------------------------------------------

	test ".agenda returns ordered entries" do
		agenda = Calendar::Schedule.agenda(team: @team)

		assert_kind_of Array, agenda
		assert_kind_of Calendar::Schedule::AgendaEntry, agenda.first

		assert_equal agenda.sort_by(&:time), agenda
	end

	# ---------------------------------------------------------
	# Export
	# ---------------------------------------------------------

	test ".export returns iCalendar text" do
		ics = Calendar::Schedule.export(
			name: "Club Calendar",
			host: "https://example.com",
			team: @team
		)

		assert_includes ics, "BEGIN:VCALENDAR"
		assert_includes ics, "END:VCALENDAR"
	end
end
