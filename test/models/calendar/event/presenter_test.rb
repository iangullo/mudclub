require "test_helper"

class Calendar::Event::PresenterTest < ActiveSupport::TestCase
	test "no-op defaults return the documented values" do
		p = build_event(kind: :meeting).presenter
		assert_equal [],   p.show_fields(nil)
		assert_equal [],   p.form_fields(nil)
		assert_nil p.show_table(nil, policy: nil)
		assert_nil p.show_targets(nil, policy: nil)
		assert_nil p.pdf(nil, nil)
	end

	test "has_time? defaults to true" do
		assert build_event(kind: :meeting).presenter.has_time?
	end

	test "header_fragments returns the input array unchanged" do
		p = build_event(kind: :meeting).presenter
		res = [ [ :sentinel ] ]
		assert_equal res, p.header_fragments(nil, res:)
	end

	test "created_notice uses the kind label and suffix" do
		I18n.with_locale(:en) do
			e = build_event(kind: :meeting)
			n = e.presenter.created_notice
			assert_match(/meeting/i, n)
			assert_match(/\(/,       n)   # notice_suffix contains " (date)"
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
