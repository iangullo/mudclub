require "test_helper"

class Calendar::Holiday::PresenterTest < ActiveSupport::TestCase
	test "has_time? is false (holidays span a whole day)" do
		refute build_holiday.presenter.has_time?
	end

	test "title_rows is 3 (subtitle + form field + gap)" do
		assert_equal 3, build_holiday.presenter.title_rows
	end

	test "header_fragments shows name as label in show mode" do
		e     = build_holiday(name: "Easter")
		frags = e.presenter.header_fragments(res: [])
		assert(frags.flatten.any? { |f| f[:kind] == :label && f[:value] == "Easter" })
	end

	test "header_fragments renders a text box for the name in form mode" do
		e     = build_holiday(name: "Easter")
		frags = e.presenter.header_fragments(res: [], form: true, cols: 2)
		assert(frags.flatten.any? { |f| f[:kind] == :text_box && f[:key] == :name })
	end
end
