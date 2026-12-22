# test/helpers/people_helper_test.rb
require "test_helper"

class PeopleHelperTest < ActionView::TestCase
	include ApplicationHelper
	include ParticipationHelper

	setup do
		@person = people(:bob)
		@policy = Class.new do
			def update? = false
		end.new
	end

	# ── person_show_header ────────────────────────────────────

	test "person_show_header renders person title, contact, birthday, and idpic placeholder" do
		rows = person_show_header(@person)
		flat = rows.flatten.grep(Hash)

		assert rows.size >= 4
		assert flat.any? { |f| f[:kind] == :label && f[:value] == @person.surname }
		assert flat.any? { |f| f[:kind] == :contact && f[:email] == @person.email }
		assert flat.any? { |f| f[:kind] == :icon_label }
	end

	test "person_show_header shows DNI string or no_id message when id_pic is false" do
		@person.update!(dni: "12345678A")
		rows = person_show_header(@person, id_pic: false)
		assert rows.flatten.grep(Hash).any? { |f| f[:kind] == :string && f[:value] == "12345678A" }

		@person.update!(dni: nil)
		rows_no_id = person_show_header(@person, id_pic: false)
		assert rows_no_id.flatten.grep(Hash).any? { |f| f[:kind] == :string && f[:value] == Person.msg(:no_id) }
	end

	test "person_show_header replaces bottom-left gap with club field for owned records" do
		membership = Membership.create!(
			person: @person, club: clubs(:mudclub), kind: :athlete,
			status: :active, joined_on: 1.month.ago.to_date
		)
		rows = person_show_header(membership)
		flat = rows.last.grep(Hash)

		assert flat.any? { |f| f[:kind] == :icon_label && f[:title] == clubs(:mudclub).nick }
	end

	# ── guardians & summary ───────────────────────────────────

	test "person_show_guardians returns nil without guardians and renders rows when present" do
		assert_nil person_show_guardians(@person)

		guardian = people(:alice)
		Relationship.create!(person: @person, related_person: guardian, kind: :guardian)

		rows = person_show_guardians(@person.reload)
		assert_equal 2, rows.size
		assert rows.flatten.grep(Hash).any? { |f| f[:kind] == :text && f[:value] == guardian.s_name }
	end

	test "person_summary_fields prepends gap to each row when requested" do
		plain  = person_summary_fields(@person, prepend_gap: false)
		gapped = person_summary_fields(@person, prepend_gap: true)

		assert_equal plain[0].size + 1, gapped[0].size
		assert_equal plain[1].size + 1, gapped[1].size
	end

	# ── forms & merge ─────────────────────────────────────────

	test "person_form_header includes female checkbox when sex: true and participation fields for owned objects" do
		res = person_form_header(@person, title: "Edit Person", sex: true)
		flat = res.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :text_box && f[:key] == :name }
		assert flat.any? { |f| f[:kind] == :text_box && f[:key] == :surname }
		assert flat.any? { |f| f[:kind] == :label_checkbox && f[:key] == :female }
		assert flat.any? { |f| f[:kind] == :date_box && f[:key] == :birthday }
	end

	test "person_form_header attaches underage guardian toggle when guardians: true" do
		res  = person_form_header(@person, title: "Candidate", guardians: true)
		bday = res.flatten.grep(Hash).find { |f| f[:kind] == :date_box && f[:key] == :birthday }

		assert_equal "underage", bday.dig(:i_data, :optional_rule)
		assert_equal "guardians", bday.dig(:i_data, :optional_target)
	end

	test "person_form_fields includes id_front and id_back upload buttons for athletes" do
		Membership.create!(
			person: @person, club: clubs(:mudclub), kind: :athlete,
			status: :active, joined_on: 1.month.ago.to_date
		)
		fields = person_form_fields(@person.reload, mandatory_email: true)
		flat   = fields.flatten.grep(Hash)

		email_box = flat.find { |f| f[:kind] == :email_box && f[:key] == :email }
		assert_equal({ length: 7 }, email_box[:mandatory])
		assert flat.any? { |f| f[:key] == :id_front }
		assert flat.any? { |f| f[:key] == :id_back }
	end

	test "person_contact_form_fields applies mandatory rules only when required: true" do
		opt = person_contact_form_fields(@person, required: false).flatten.grep(Hash)
		req = person_contact_form_fields(@person, required: true).flatten.grep(Hash)

		assert_nil opt.find { |f| f[:key] == :name }[:mandatory]
		assert_equal({ length: 2 }, req.find { |f| f[:key] == :name }[:mandatory])
		assert_equal({ length: 7 }, req.find { |f| f[:key] == :email }[:mandatory])
	end

	test "person_merge_fields defaults radio selection to keep for persisted person and create for new" do
		candidate = people(:alice)

		persisted_group = person_merge_fields(@person, [ candidate ], {}).flatten.grep(Hash).find { |f| f[:kind] == :radio_group }
		assert_equal "__keep__", persisted_group[:value]

		new_person = Person.new
		new_group  = person_merge_fields(new_person, [ candidate ], {}).flatten.grep(Hash).find { |f| f[:kind] == :radio_group }
		assert_equal "__new__", new_group[:value]
	end

	private
		def device            = "desktop"
		def date_string(date) = date&.strftime("%Y/%m/%d").to_s
end
