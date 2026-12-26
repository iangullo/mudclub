require "test_helper"

class EventsHelperTest < ActionView::TestCase
	include RoutingHelper

	setup do
		@policy = Class.new do
			def new?        = true
			def destroy?    = true
			def export?     = false
			def attendance? = false
			def copy?       = false
		end.new
		@cal = nil
		@rdx = nil
	end

	test "event_header delegates to event presenter header" do
		@event = build_event(kind: :meeting, start_time: Time.zone.parse("2026-05-10 18:30"))
		res    = event_header

		assert_kind_of Array, res
		assert res.flatten.any? { |f| f.is_a?(Hash) && f[:kind] == :string && f[:value] == @event.date_string }
	end

	test "event_attendance_form renders roster checkboxes and hidden routing inputs" do
		@event  = persisted_match
		@team   = @event.team
		@rdx    = "1"
		@teamid = @team.id

		rows = event_attendance_form
		flat = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :select_checkboxes && f[:key] == :athlete_assignment_ids }
		assert flat.any? { |f| f[:kind] == :hidden && f[:key] == :rdx && f[:value] == "1" }
		assert flat.any? { |f| f[:kind] == :hidden && f[:key] == :team_id && f[:value] == @team.id }
	end

	test "event_copy appends copy, duration, id, and rdx hidden inputs" do
		@event = persisted_match
		@team  = @event.team
		@teams = [ { id: @team.id, name: @team.name } ]
		@rdx   = "2"

		rows   = event_copy
		hidden = rows.last

		assert hidden.any? { |f| f[:kind] == :hidden && f[:key] == :copy && f[:value] == true }
		assert hidden.any? { |f| f[:kind] == :hidden && f[:key] == :duration && f[:value] == @event.duration }
		assert hidden.any? { |f| f[:kind] == :hidden && f[:key] == :id && f[:value] == @event.id }
		assert hidden.any? { |f| f[:kind] == :hidden && f[:key] == :rdx && f[:value] == "2" }
	end

	test "event_index_header builds calendar title and team division row" do
		team = persisted_match.team
		rows = event_index_header(team:)

		assert_equal 3, rows.size
		assert rows.flatten.any? { |f| f.is_a?(Hash) && f[:kind] == :title && f[:value] == team.name }
		assert rows.flatten.any? { |f| f.is_a?(Hash) && f[:kind] == :string && f[:value].include?(team.season.name) }
	end

	test "event_pdf_header builds 2-row club and event metadata header" do
		@event = persisted_match
		rows   = event_pdf_header

		assert_equal 2, rows.size
		assert_equal :header_icon, rows[0][0][:kind]
		assert rows.flatten.any? { |f| f.is_a?(Hash) && f[:kind] == :label && f[:value] == @event.date_string }
		assert rows.flatten.any? { |f| f.is_a?(Hash) && f[:kind] == :label && f[:value] == @event.time_string }
	end

	test "event_list_table renders mixed team events without raising on non-matches" do
		match   = persisted_match(start_time: Time.current + 1.day)
		@team   = match.team
		@club   = @team.club
		build_session(team: @team, start_time: Time.current + 2.days).tap(&:save!)

		rows       = event_list_table(@team)
		table_rows = rows.last.first[:rows]

		assert_equal 2, rows.size # toprow + table
		assert_equal 2, table_rows.size
	end

	test "event_list_table renders club upcoming events and excludes team-specific holidays" do
		match = persisted_match(start_time: Time.current + 1.day)
		@club = match.club
		team_holiday = build_holiday(club: @club, team: match.team, start_time: Time.current + 2.days).tap(&:save!)
		club_holiday = build_holiday(club: @club, team: nil, start_time: Time.current + 3.days).tap(&:save!)

		rows       = event_list_table(@club)
		table_rows = rows.last.first[:rows]
		urls       = table_rows.map { |r| r[:url] }

		assert_equal 2, table_rows.size
		assert urls.any? { |u| u.include?(match.id.to_s) }
		assert urls.any? { |u| u.include?(club_holiday.id.to_s) }
		refute urls.any? { |u| u.include?(team_holiday.id.to_s) }
	end

	private
		def current_user = nil
end
