require "test_helper"

class AssignmentsHelperTest < ActionView::TestCase
	include ApplicationHelper
	include ParticipationHelper
	include PeopleHelper
	include RoutingHelper

	setup do
		@club   = clubs(:mudclub)
		@team   = teams(:senior_a)
		@rdx    = nil
		@search = nil
		@staff  = nil
		@kind   = nil
		@policy = Class.new do
			def new?    = true
			def update? = false
		end.new

		@membership = Membership.create!(
			person: people(:bob),
			club: @club,
			kind: :athlete,
			status: :active,
			joined_on: 1.month.ago.to_date
		)
		@assignment = Assignment.create!(
			membership: @membership,
			team: @team,
			kind: :athlete,
			status: :active,
			starts_on: 1.month.ago.to_date,
			number: "10",
			notes: "Starting guard"
		)
	end

	# ── context & show fields ─────────────────────────────────

	test "assignment_context returns club, member, team, and membership_kind" do
		ctx = assignment_context(@assignment)

		assert_equal @club, ctx[:club]
		assert_equal @membership, ctx[:member]
		assert_equal @team, ctx[:team]
		assert_equal :athlete, ctx[:membership_kind]
	end

	test "assignment_show_fields includes ends_on row only when present" do
		active_rows = assignment_show_fields(@assignment)
		assert_equal 2, active_rows.size # starts_on + notes

		@assignment.update!(ends_on: Date.current, status: :terminated)
		ended_rows = assignment_show_fields(@assignment)
		assert_equal 3, ended_rows.size # starts_on + ends_on + notes
	end

	# ── forms ─────────────────────────────────────────────────

	test "assignment_form_header and assignment_form_fields render member title and notes editor" do
		hdr = assignment_form_header(@assignment, :new)
		assert hdr.flatten.grep(Hash).any? { |f| f[:kind] == :title && f[:value] == @membership.kind_label }

		fields = assignment_form_fields(@assignment).flatten.grep(Hash)
		assert fields.any? { |f| f[:kind] == :rich_text_area && f[:key] == :notes }
		assert fields.any? { |f| f[:kind] == :hidden && f[:key] == :membership_id && f[:value] == @membership.id }
	end

	test "assignment_form_kind_fields renders number box for athletes and role selector for staff/coaches" do
		athlete_fields = assignment_form_kind_fields(@assignment).flatten.grep(Hash)
		assert athlete_fields.any? { |f| f[:kind] == :number_box && f[:key] == :number && f[:value] == "10" }
		assert athlete_fields.any? { |f| f[:kind] == :hidden && f[:key] == :kind && f[:value] == :athlete }

		coach_member = Membership.create!(
			person: people(:alice), club: @club, kind: :coach,
			status: :active, joined_on: 1.month.ago.to_date
		)
		coach_assign = Assignment.new(membership: coach_member, team: @team, kind: :head_coach)
		coach_fields = assignment_form_kind_fields(coach_assign).flatten.grep(Hash)
		assert coach_fields.any? { |f| f[:kind] == :select_collection && f[:key] == :kind }
	end

	# ── routing & return paths ────────────────────────────────

	test "edit_assignment_path, new_assignment_path, and assignments_base_path resolve nested scopes" do
		assert_equal edit_club_team_assignment_path(@club, @team, @assignment, status: false), edit_assignment_path(@assignment)
		assert_equal edit_club_team_assignment_path(@club, @team, @assignment), edit_assignment_path(@assignment, status: nil)
		assert_equal new_club_team_assignment_path(@club, @team), new_assignment_path
		assert_equal club_team_path(@club, @team), assignments_base_path

		@team = nil
		assert_equal new_club_assignment_path(@club), new_assignment_path
		assert_equal club_path(@club), assignments_base_path

		@club = nil
		assert_raises(ArgumentError) { new_assignment_path }
	end

	test "assignment_return_path routes board members, team athletes, and team coaches to their respective views" do
		assert_equal path_for(@team, action: :roster), assignment_return_path(@assignment)

		coach_member = Membership.create!(
			person: people(:alice), club: @club, kind: :coach,
			status: :active, joined_on: 1.month.ago.to_date
		)
		coach_assign = Assignment.create!(
			membership: coach_member, team: @team, kind: :head_coach,
			status: :active, starts_on: 1.month.ago.to_date
		)
		assert_equal path_for(@team), assignment_return_path(coach_assign)

		board_member = Membership.create!(
			person: people(:alice), club: @club, kind: :board_member,
			status: :active, joined_on: 1.month.ago.to_date
		)
		board_assign = Assignment.create!(
			membership: board_member, kind: :president,
			status: :active, starts_on: 1.month.ago.to_date
		)
		assert_includes assignment_return_path(board_assign), club_assignments_path(@club)
	end

	# ── history table ─────────────────────────────────────────

	test "assignment_history_table builds columns for athlete, coach, and board_member kinds" do
		athlete_tbl = assignment_history_table(:athlete, [ @assignment ])
		assert_equal 4, athlete_tbl[:title].size
		assert_equal "10", athlete_tbl[:rows].first[:items][0][:value]
		assert_equal @team.name, athlete_tbl[:rows].first[:items][1][:value]

		board_member = Membership.create!(
			person: people(:alice), club: @club, kind: :board_member,
			status: :active, joined_on: 1.month.ago.to_date
		)
		board_assign = Assignment.create!(
			membership: board_member, kind: :president,
			status: :active, starts_on: 1.month.ago.to_date
		)
		board_tbl = assignment_history_table(:board_member, [ board_assign ])
		assert_equal 3, board_tbl[:title].size
		assert_equal 1, board_tbl[:rows].size
	end

	private
		def date_string(date) = date&.strftime("%Y/%m/%d").to_s
		def device            = "desktop"
end
