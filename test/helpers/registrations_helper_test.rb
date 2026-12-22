require "test_helper"

class RegistrationsHelperTest < ActionView::TestCase
	include ApplicationHelper
	include ParticipationHelper
	include PeopleHelper
	include RoutingHelper

	setup do
		@club         = clubs(:mudclub)
		@team         = teams(:senior_a)
		@rdx          = nil
		@token        = nil
		@kind         = :athlete
		@signed_in    = true
		@policy       = Class.new do
			def new?    = true
			def update? = false
		end.new

		@candidate = AdmissionPerson.create!(
			name: "Lucas", surname: "Gomez",
			birthday: 12.years.ago.to_date, female: false
		)
		@guardian = AdmissionPerson.create!(
			name: "Alice", surname: "Gomez",
			birthday: 40.years.ago.to_date, female: true,
			email: "alice.gomez@example.com", phone: "+34600111222"
		)
		@registration = Registration.create!(
			club: @club,
			requested_team: @team,
			candidate: @candidate,
			guardian1: @guardian,
			requester: @guardian,
			requester_kind: :guardian,
			kind: :athlete,
			status: :under_review
		)
	end

	# ── headers & show fields ─────────────────────────────────

	test "registration_header includes club nick, team name, and status field" do
		rows = registration_header(@registration)
		flat = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :title && f[:value].include?(@club.nick) }
		assert flat.any? { |f| f[:kind] == :subtitle && f[:value].include?(@team.name) }
		assert flat.any? { |f| f[:kind] == :symbol && f.dig(:symbol, :concept) == :status }
	end

	test "registration_show_header appends guardians label for minors" do
		rows = registration_show_header(@registration)
		assert rows.last.any? { |f| f.is_a?(Hash) && f[:kind] == :label && f[:value] == Relationship.kind_label(:guardian, :plural) }
	end

	test "registration_show_fields renders guardians and distinct requester" do
		other_requester = AdmissionPerson.create!(
			name: "Carlos", surname: "Perez",
			birthday: 38.years.ago.to_date, female: false,
			email: "carlos@example.com", phone: "+34600333444"
		)
		@registration.update!(requester: other_requester, requester_kind: "other")

		rows = registration_show_fields(@registration)
		flat = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :text && f[:value] == @guardian.to_s }
		assert flat.any? { |f| f[:kind] == :text && f[:value] == other_requester.to_s }
	end

	# ── forms & messages ──────────────────────────────────────

	test "registration_form_fields includes team selector and token hidden input when present" do
		@token = "secret-token-123"
		rows   = registration_form_fields(@registration, action: :new)
		flat   = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :select_box && f[:key] == :requested_team_id }
		assert flat.any? { |f| f[:kind] == :hidden && f[:key] == :token && f[:value] == "secret-token-123" }
	end

	test "registration_message_fields switches between mandatory message and remarks" do
		reject_fields = registration_message_fields(@registration, action: :reject).flatten.grep(Hash)
		area_reject   = reject_fields.find { |f| f[:kind] == :text_area }
		assert_equal :message, area_reject[:key]
		assert_equal({ length: 3 }, area_reject[:mandatory])

		new_fields = registration_message_fields(@registration, action: :new).flatten.grep(Hash)
		area_new   = new_fields.find { |f| f[:kind] == :text_area }
		assert_equal :remarks, area_new[:key]
		assert_nil area_new[:mandatory]
	end

	# ── tables & buttons ──────────────────────────────────────

	test "registrations_table renders club column when @clubs is set and add button when allowed" do
		@clubs = [ @club ]
		tbl    = registrations_table([ @registration ])

		assert tbl[:title].any? { |c| c[:kind] == :button }
		assert_equal 1, tbl[:rows].size
		assert tbl[:rows].first[:items].any? { |c| c[:kind] == :normal && c[:value].include?(@candidate.surname) }
	end

	test "registration_messages_table returns nil when empty and renders rows when messages exist" do
		assert_nil registration_messages_table([])

		msg = RegistrationMessage.create!(
			registration: @registration,
			author_kind: :requester,
			body: "Please upload ID card"
		)
		tbl = registration_messages_table([ msg ])
		assert_equal 1, tbl[:rows].size
		assert_equal "Please upload ID card", tbl[:rows].first[:items].last[:value]
	end

	test "registration_button builds submit button for :reject and patch action link otherwise" do
		reject_btn = registration_button(:reject)
		assert_equal :submit, reject_btn[:type]
		assert_equal "commit", reject_btn[:name]

		approve_btn = registration_button(:approve)
		assert_nil approve_btn[:type]
		assert_equal :patch, approve_btn.dig(:data, :turbo_method)
	end

	test "my_registrations_header and my_registrations_table handle signed-in and anonymous token views" do
		@signed_in = false
		anon_hdr   = my_registrations_header
		assert_kind_of Array, anon_hdr

		tbl = my_registrations_table([ @registration ], tokens: { @registration.id => "tok-xyz" })
		assert_equal 1, tbl[:rows].size
		assert_includes tbl[:rows].first[:url], "tok-xyz"

		tbl_no_tok = my_registrations_table([ @registration ], tokens: {})
		assert_equal "#", tbl_no_tok[:rows].first[:url]
	end

	private
		def date_string(date) = date&.strftime("%Y/%m/%d").to_s
		def device            = "desktop"
		def user_signed_in?   = @signed_in
end
