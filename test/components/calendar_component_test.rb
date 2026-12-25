# test/components/calendar_component_test.rb
# =================================================
require "test_helper"

class CalendarComponentTest < ViewComponent::TestCase
	setup do
		@month = Date.current
		@team  = teams(:north_senior)
	end

	def render_calendar(**opts)
		render_inline(
			CalendarComponent.new(
				anchor: {
					url: "/clubs/#{@team.club_id}/teams/#{@team.id}/events",
					rdx: 1
				},
				create_url: "/clubs/#{@team.club_id}/teams/#{@team.id}/events/new",
				start_date: @month,
				owner: @team,
				**opts
			)
		)
	end

	test "renders calendar wrapper" do
		render_calendar

		assert_selector "#calendar"
		assert_selector "table"
	end

	test "renders weekday headings" do
		I18n.with_locale(:en) do
			render_calendar

			Calendar::I18n.val(:daynames_short).rotate do |day|
				assert_text day
			end
		end
	end

	test "renders one week row pair per calendar week" do
		render_calendar

		assert_selector "tbody > tr", count: 10   # five weeks × two rows
	end

	test "renders supplied event title" do
		render_calendar(events: [ events(:train_north) ])

		assert_selector ".calendar_event-btn", count: 1
		assert_text events(:train_north).to_s
	end

	test "renders multiple supplied events" do
		training = events(:train_north)
		match    = events(:match_north)

		training.update!(
			start_time: @month.change(day: 10).change(hour: 10),
			end_time:   @month.change(day: 10).change(hour: 11)
		)

		match.update!(
			start_time: @month.change(day: 10).change(hour: 12),
			end_time:   @month.change(day: 10).change(hour: 14)
		)

		render_calendar(events: [ training, match ])

		assert_selector ".calendar_event-btn", count: 2
	end

	test "team creation dropdown contains supported event kinds" do
		render_calendar(create_url: "/clubs/#{@team.club}/teams/#{@team}/events/new")

		assert_text Calendar::Catalog::EventKinds.label(:session)
		assert_text Calendar::Catalog::EventKinds.label(:match)
		assert_text Calendar::Catalog::EventKinds.label(:holiday)
	end

	test "renders club holiday creation buttons on empty days" do
		url =  "/clubs/#{clubs(:north).id}/events"
		render_inline(
			CalendarComponent.new(
				anchor: { url: },
				create_url: "#{url}/events/new",
				start_date: @month,
				owner: clubs(:north)
			)
		)

		assert_selector ".add-btn"
	end

	test "does not render create buttons without create_url" do
		render_calendar

		assert_no_selector ".add-btn"
	end

	test "prefers explicitly supplied events over owner events" do
		render_calendar(events: [])

		assert_no_selector ".calendar_event-btn"
	end
end
