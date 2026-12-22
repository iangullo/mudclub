require "test_helper"

class MembershipsHelperTest < ActionView::TestCase
	include ApplicationHelper
	include ParticipationHelper
	include PeopleHelper
	include RoutingHelper

	setup do
		@club   = clubs(:mudclub)
		@person = people(:bob)
		@rdx    = nil
		@search = nil
		@status = nil
		@kind   = :athlete
		@policy = Class.new do
			def new?    = true
			def update? = false
		end.new

		@member = Membership.create!(
			person: @person,
			club: @club,
			kind: :athlete,
			status: :active,
			joined_on: 2.months.ago.to_date
		)
	end

	# ── details & show fields ─────────────────────────────────

	test "membership_details_fields includes left_on row only when terminated" do
		active_rows = membership_details_fields(@member)
		assert_equal 1, active_rows.size

		@member.update!(left_on: Date.current, status: :terminated)
		left_rows = membership_details_fields(@member)
		assert_equal 2, left_rows.size
	end

	test "membership_show_fields includes notes block only when notes are present" do
		no_notes = membership_show_fields(@member)
		assert_equal 1, no_notes.size # Assignments label only

		@member.update!(notes: "Transferred from youth squad")
		with_notes = membership_show_fields(@member)
		assert_equal 3, with_notes.size # notes label + notes text_field + Assignments label
	end

	# ── forms & routing ───────────────────────────────────────

	test "membership_form_header and membership_form_fields build editor and hidden kind input" do
		hdr = membership_form_header(@member, :edit)
		assert hdr.flatten.grep(Hash).any? { |f| f[:kind] == :title && f[:value] == Membership.act(:edit) }

		fields = membership_form_fields(@member).flatten.grep(Hash)
		assert fields.any? { |f| f[:kind] == :rich_text_area && f[:key] == :notes }
		assert fields.any? { |f| f[:kind] == :hidden && f[:key] == :kind && f[:value].to_s == "athlete" }
	end

	test "membership_form_path resolves member path when persisted and collection path when new" do
		assert_equal club_member_path(@club, @member), membership_form_path

		@member = Membership.new(club: @club, person: @person, kind: :athlete)
		assert_equal club_members_path(@club), membership_form_path
	end

	# ── tables ────────────────────────────────────────────────

	test "memberships_table and membership_history_table build rows for memberships" do
		tbl = memberships_table(members: [ @member ])
		assert_equal 1, tbl[:rows].size
		assert_equal @person.s_name, tbl[:rows].first[:items][1][:value]

		hist = membership_history_table([ @member ])
		assert_equal 4, hist[:title].size
		assert_equal 1, hist[:rows].size
		assert_includes hist[:rows].first[:url], club_member_path(@club, @member)
	end

	private
		def date_string(date) = date&.strftime("%Y/%m/%d").to_s
		def device            = "desktop"
end
