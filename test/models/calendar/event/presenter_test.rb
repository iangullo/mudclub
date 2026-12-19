require "test_helper"

class Calendar::Event::PresenterTest < ActiveSupport::TestCase
	test "no-op defaults return the documented values" do
		p = build_event(kind: :meeting).presenter
		assert_equal [], p.show_fields
		assert_equal [], p.form_fields
		assert_nil p.show_table(policy: nil)
		assert_nil p.show_targets(policy: nil)
		assert_nil p.pdf(nil)
	end

	test "has_time? defaults to true" do
		assert build_event(kind: :meeting).presenter.has_time?
	end

	test "header_fragments returns the input array unchanged" do
		p   = build_event(kind: :meeting).presenter
		res = [ [ :sentinel ] ]
		assert_equal res, p.header_fragments(res:)
	end

	test "header builds show and form headers with top-right date/time controls" do
		p = build_event(kind: :meeting, start_time: Time.zone.parse("2026-05-10 18:30")).presenter

		show_hdr = p.header(policy: nil, user: nil)
		assert show_hdr.flatten.any? { |f| f.is_a?(Hash) && f[:kind] == :string && f[:value] == p.event.date_string },
		       "Expected :string item with #{p.event.date_string.inspect} in #{show_hdr.inspect}"

		form_hdr = p.header(policy: nil, user: nil, form: true, cal: "1", rdx: "0")
		assert form_hdr.flatten.any? { |f| f.is_a?(Hash) && f[:kind] == :date_box && f[:key] == :start_date }
		assert form_hdr.flatten.any? { |f| f.is_a?(Hash) && f[:kind] == :time_box && f[:key] == :hour }
		assert form_hdr.flatten.any? { |f| f.is_a?(Hash) && f[:kind] == :hidden && f[:key] == :cal && f[:value] == "1" }
	end

	test "created_notice uses the kind label and suffix" do
		I18n.with_locale(:en) do
			e = build_event(kind: :meeting)
			n = e.presenter.created_notice
			assert_match(/meeting/i, n)
			assert_match(/\(/, n) # notice_suffix contains " (date)"
		end
	end

	test "updated_notice returns no_data when unchanged" do
		assert_equal UI::Status.msg(:no_data),
		             build_event(kind: :meeting).presenter.updated_notice("x", changed: false)
	end

	test "sport accessor returns the specific sport instance" do
		p = build_match.presenter
		assert_instance_of Basketball, p.send(:sport)
	end
end
