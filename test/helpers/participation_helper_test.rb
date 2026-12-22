require "test_helper"

class ParticipationHelperTest < ActionView::TestCase
	include ApplicationHelper
	include PeopleHelper
	include RoutingHelper

	setup do
		@club   = clubs(:mudclub)
		@team   = teams(:senior_a)
		@person = people(:bob)
		@rdx    = nil
		@search = nil
		@status = nil
		@kind   = nil
		@policy = Class.new do
			def new?    = true
			def update? = false
		end.new

		@membership = Membership.create!(
			person: @person,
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
			number: "12"
		)
	end

	# ── participation_header & fields ─────────────────────────

	test "participation_header renders athlete jersey number and contact details for Assignment" do
		rows = participation_header(@assignment)
		flat = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :subtitle && f[:value] == "#12" }
		assert flat.any? { |f| f[:kind] == :contact && f[:email] == @person.email }
		assert flat.any? { |f| f[:kind] == :icon_label && f[:title] == @club.nick }
	end

	test "participation_header appends guardian rows when person has guardians" do
		guardian = people(:alice)
		Relationship.create!(person: @person, related_person: guardian, kind: :guardian)

		rows = participation_header(@membership.reload)
		assert rows.flatten.grep(Hash).any? { |f| f[:kind] == :text && f[:value] == guardian.s_name }
	end

	test "participation_club_field shows none placeholder when object has no club" do
		orphan = Struct.new(:club).new(nil)
		field  = participation_club_field(orphan)

		assert_equal :string, field[:kind]
		assert_includes field[:value], Club.fld(:none)
	end

	# ── participation_status_field ────────────────────────────

	test "participation_status_field renders action button, icon symbol, or icon_label" do
		btn = participation_status_field(@assignment, status_url: "/status", f_opts: { align: :left })
		assert_equal :button, btn[:kind]
		assert_equal :modal, btn.dig(:button, :frame)

		sym = participation_status_field(@assignment, just_icon: true, f_opts: { align: :center })
		assert_equal :symbol, sym[:kind]

		lbl = participation_status_field(@assignment, just_icon: false, f_opts: { align: :left })
		assert_equal :icon_label, lbl[:kind]
	end

	# ── origin & routing helpers ──────────────────────────────

	test "participation_origin and index_path_for resolve team, member, and club scopes" do
		@member = @membership
		assert_equal :team, participation_origin
		assert_equal path_for(@team, action: :roster, search: nil, rdx: nil), participation_index_path

		@team = nil
		assert_equal :member, participation_origin
		assert_equal path_for(@membership, kind: nil, search: nil, rdx: nil), participation_index_path

		@member = nil
		assert_equal :club, participation_origin
		assert_equal club_assignments_path(@club, kind: nil, search: nil, rdx: nil), participation_index_path
	end

	# ── participation_table ───────────────────────────────────

	test "participation_table renders empty state when objects are nil or empty" do
		assert_equal UI::Status.val(:empty), participation_table([])[:title].first[:value]
		assert_equal [], participation_table(nil)[:rows]
	end

	test "participation_table renders athlete rows with age, jersey number, and add button" do
		@kind = :athlete
		tbl   = participation_table([ @assignment ], kind: :athlete)

		assert tbl[:title].any? { |c| c[:kind] == :button }
		assert_equal 1, tbl[:rows].size
		assert tbl[:rows].first[:items].any? { |c| c.is_a?(Hash) && c[:value] == "12" }
	end

	test "participation_table renders board_member role column" do
		board_member = Membership.create!(
			person: people(:alice), club: @club, kind: :board_member,
			status: :active, joined_on: 1.month.ago.to_date
		)
		board_assign = Assignment.create!(
			membership: board_member, kind: :president,
			status: :active, starts_on: 1.month.ago.to_date
		)

		@kind = :board_member
		tbl   = participation_table([ board_assign ], kind: :board_member)

		assert_equal 1, tbl[:rows].size
		assert tbl[:rows].first[:items].any? { |c| c.is_a?(Hash) && c[:value] == board_assign.kind_label(board_member.kind_gender) }
	end

	private
		def date_string(date) = date&.strftime("%Y/%m/%d").to_s
		def device            = "desktop"
end
