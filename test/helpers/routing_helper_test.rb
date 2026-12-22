require "test_helper"

class RoutingHelperTest < ActionView::TestCase
	include RoutingHelper

	setup do
		@club   = clubs(:mudclub)
		@team   = teams(:senior_a)
		@user   = nil
		@member = nil
		@owner  = nil
		@rdx    = nil
		@status = nil
		@token  = nil
		@kind   = nil
		@params = {}
	end

	# ── resource_route ────────────────────────────────────────

	test "resource_route raises ArgumentError when passed a Class" do
		assert_raises(ArgumentError) { resource_route(Club) }
	end

	test "resource_route builds top-level and club-scoped chains" do
		assert_equal [ @club ], resource_route(@club)
		assert_equal [ @club, @team ], resource_route(@team)
		assert_equal [ @club, locations(:home_court) ], resource_route(locations(:home_court))
	end

	test "resource_route nests Assignment, Event, and Registration under team only when team is present" do
		team_event = build_match(club: @club, team: @team)
		club_event = build_holiday(club: @club, team: nil)

		assert_equal [ @club, @team, team_event ], resource_route(team_event)
		assert_equal [ @club, club_event ], resource_route(club_event)

		candidate = AdmissionPerson.new(name: "A", surname: "B")
		team_reg  = Registration.new(club: @club, requested_team: @team, candidate:)
		club_reg  = Registration.new(club: @club, requested_team: nil, candidate:)

		assert_equal [ @club, @team, team_reg ], resource_route(team_reg)
		assert_equal [ @club, club_reg ], resource_route(club_reg)
	end

	test "resource_route resolves Document under Club, User, or Registration and raises otherwise" do
		doc = Document.new

		assert_equal [ @club, doc ], resource_route(doc, owner: @club)

		u = users(:admin_user)
		assert_equal [ u, doc ], resource_route(doc, owner: u)

		reg = Registration.new(club: @club)
		assert_equal [ @club, reg, doc ], resource_route(doc, owner: reg, club: @club)

		assert_raises(ArgumentError) { resource_route(doc, owner: nil) }
	end

	# ── path_for, edit_path_for, new_path_for ─────────────────

	test "path_for, edit_path_for, and new_path_for build polymorphic URLs and preserve explicit options" do
		@token = "stale-token"
		url    = path_for(@team, token: "explicit-token", rdx: 2)

		assert_includes url, club_team_path(@club, @team)
		assert_includes url, "token=explicit-token"
		assert_includes url, "rdx=2"

		@token = nil
		assert_equal edit_club_team_path(@club, @team), edit_path_for(@team)
		assert_equal new_club_team_path(@club), new_path_for(@club, :team)
	end

	# ── parent_path_for & index_path_for ──────────────────────

	test "parent_path_for returns nil for top-level records and parent path for nested records" do
		assert_nil parent_path_for(@club)
		assert_equal club_path(@club), parent_path_for(@team)

		team_event = build_match(club: @club, team: @team)
		assert_equal club_team_path(@club, @team), parent_path_for(team_event)
	end

	test "index_path_for dispatches across rdx values" do
		assert_equal club_teams_path(@club), index_path_for(@team, rdx: nil)
		assert_equal user_path(current_user, rdx: 1), index_path_for(@team, rdx: 1)
		assert_equal log_club_path(@club, rdx: 2), index_path_for(@team, rdx: 2)
		assert_equal root_path, index_path_for(@team, rdx: 99)
	end

	test "index_path_for with rdx 3 checks member_id and user_id params" do
		@params = { member_id: "123" }
		assert_equal club_members_path(@club, rdx: 3), index_path_for(@team, rdx: 3)

		u = users(:admin_user)
		@params = { user_id: u.id }
		assert_equal user_path(u, rdx: 3, user_id: u.id), index_path_for(@team, rdx: 3)
	end

	# ── routing_opts context rules ────────────────────────────

	test "routing_opts attaches member_id and kind for non-Membership records and omits member_id for Membership" do
		membership = Membership.create!(
			person: people(:bob), club: @club, kind: :athlete,
			status: :active, joined_on: 1.month.ago.to_date
		)
		@member = membership
		@kind   = :athlete

		team_url = path_for(@team)
		assert_includes team_url, "member_id=#{membership.id}"
		assert_includes team_url, "kind=athlete"

		member_url = path_for(membership)
		refute_includes member_url, "member_id="
		assert_includes member_url, "kind=athlete"
	end

	# ── draft_path ────────────────────────────────────────────

	test "draft_path raises when draft is nil and routes published vs unpublished drafts" do
		assert_raises(ArgumentError) { draft_path(nil) }

		drill = drills(:warmup)
		published_draft = Struct.new(:id, :published?, :published, :published_class) do
			def workspace_helper(action) = "#{action}_draft_drill_path"
		end.new(42, true, drill, Training::Drill)

		assert_equal edit_drill_path(drill, draft_id: 42), draft_path(published_draft, action: :edit)

		unpublished_draft = Struct.new(:id, :published?, :published, :published_class) do
			def workspace_helper(action) = "#{action}_draft_drill_path"
		end.new(42, false, nil, Training::Drill)

		assert_equal new_drill_path(draft_id: 42), draft_path(unpublished_draft, action: :edit)
	end

	private
		def current_user = users(:admin_user)
		def params       = @params
end
