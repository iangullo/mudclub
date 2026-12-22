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

	test "header omits time controls and handles club-wide holidays without a team" do
		e = build_holiday(team: nil, club: clubs(:mudclub), name: "Summer Break", start_time: Time.zone.parse("2026-08-15 00:00"))

		show_hdr = e.presenter.header(policy: nil, user: nil)
		refute show_hdr.flatten.any? { |f| f.is_a?(Hash) && f[:symbol] == :clock }

		form_hdr = e.presenter.header(policy: nil, user: nil, form: true)
		refute form_hdr.flatten.any? { |f| f.is_a?(Hash) && f[:kind] == :time_box }
		refute form_hdr.flatten.any? { |f| f.is_a?(Hash) && f[:kind] == :hidden && f[:key] == :team_id }
	end
end
