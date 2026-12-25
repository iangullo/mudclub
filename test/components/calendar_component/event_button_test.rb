# test/components/calendar_component/event_button_test.rb
# =================================================
require "test_helper"

class CalendarComponent::EventButtonTest < ActiveSupport::TestCase
	include ViewComponent::TestHelpers

	setup do
		@club     = clubs(:mudclub)
		@team     = teams(:senior_a)
		@location = locations(:home_court)
		@start    = Date.current.beginning_of_month
	end

	def render_button(event, rdx: nil)
		render_inline(
			CalendarComponent::EventButton.new(event, rdx:).button
		).to_html
	end

	def make_event(kind:, **attrs)
		Calendar::Event.create!(
			club: @club,
			team: @team,
			location: @location,
			start_time: @start + 18.hours,
			end_time: @start + 20.hours,
			kind:,
			**attrs
		)
	end

	test "training events render blue buttons" do
		html = render_button(make_event(kind: :training))

		assert_includes html, "bg-blue-300"
		assert_includes html, "hover:bg-blue-700"
	end

	test "train alias renders exactly like session" do
		html = render_button(make_event(kind: :train))

		assert_includes html, "bg-blue-300"
	end

	test "holiday renders modal button" do
		html = render_button(make_event(kind: :holiday))

		assert_includes html, "bg-gray-300"
		assert_includes html, 'data-turbo-frame="modal"'
	end

	test "rest alias renders as holiday" do
		html = render_button(make_event(kind: :rest))

		assert_includes html, "bg-gray-300"
		assert_includes html, 'data-turbo-frame="modal"'
	end

	test "winning match renders green" do
		match = make_event(kind: :match).specific

		def match.total_score
			{
				ours: { team: "Mud", points: 90 },
				opps: { team: "ABC", points: 70 }
			}
		end

		html = render_button(match)

		assert_includes html, "bg-green-300"
	end

	test "drawn match renders yellow" do
		match = make_event(kind: :match).specific

		def match.total_score
			{
				ours: { team: "Mud", points: 10 },
				opps: { team: "ABC", points: 10 }
			}
		end

		html = render_button(match)

		assert_includes html, "bg-yellow-300"
	end

	test "losing match renders red" do
		match = make_event(kind: :match).specific

		def match.total_score
			{
				ours: { team: "Mud", points: 60 },
				opps: { team: "ABC", points: 70 }
			}
		end

		html = render_button(match)

		assert_includes html, "bg-red-300"
	end

	test "links to the event page" do
		event = make_event(kind: :training)

		html = render_button(event)

		assert_includes html,
			"/clubs/#{@club.id}/teams/#{@team.id}/events/#{event.id}?cal=true"
	end

	test "includes rdx parameter" do
		event = make_event(kind: :training)

		html = render_button(event, rdx: 7)

		assert_includes html, "rdx=7"
	end

	test "calendar tooltip is layered above other content" do
		render_inline(
			ButtonComponent.new(
				kind: :calendar_event,
				color: :blue,
				label: "Training",
				url: "/events/1",
				tooltip: "Details"
			)
		)

		assert_selector ".z-40"
		assert_selector ".group-hover\\:opacity-100"
	end

	test "calendar tooltip tables default to left alignment" do
		render_inline(
			ButtonComponent.new(
				kind: :calendar_event,
				color: :blue,
				label: "Training",
				url: "/events/1",
				tooltip: {
					rows: [ [ "Duration", "60 min" ] ]
				}
			)
		)

		assert_selector "table.text-left"
		assert_selector "td.text-left"
	end

	test "session tooltip contains title and time" do
		event = make_event(kind: :training, name: "Morning Session")

		html = render_button(event)

		assert_includes html, event.to_s
		assert_includes html, event.time_string(true)
	end

	test "match tooltip contains score" do
		match = make_event(kind: :match).specific

		def match.total_score
			{
				ours: { team: "Mud", points: 82 },
				opps: { team: "ABC", points: 76 }
			}
		end

		html = render_button(match)

		assert_includes html, "Mud"
		assert_includes html, "ABC"
		assert_includes html, "82"
		assert_includes html, "76"
	end

	test "uses the team's sport namespace" do
		event = make_event(kind: :training)

		html = render_button(event)

		assert_includes html, @team.sport.name
	end

	test "builds a button component" do
		wrapper = CalendarComponent::EventButton.new(
			make_event(kind: :training),
			rdx: nil
		)

		assert_kind_of ButtonComponent, wrapper.button
	end
end
