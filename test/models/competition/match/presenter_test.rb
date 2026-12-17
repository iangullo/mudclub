require "test_helper"

class Competition::Match::PresenterTest < ActiveSupport::TestCase
	test "form_cols is 2" do
		assert_equal 2, build_match.presenter.form_cols
	end

	test "show_fields delegates to sport.match_show" do
		e = build_match
		p = e.presenter
		called = false
		p.send(:sport).define_singleton_method(:match_show) { |_e| called = true; [] }
		p.show_fields(view_double, policy: nil)
		assert called
	end

	test "form_fields delegates to sport.match_form" do
		e = build_match
		p = e.presenter
		called = false
		p.send(:sport).define_singleton_method(:match_form) { |_e, new:| called = true; [] }
		p.form_fields(view_double, policy: nil, new: true)
		assert called
	end

	test "roster_table uses outings when match_outings returns a config" do
		e = build_match
		e.presenter.send(:sport).define_singleton_method(:match_outings) { |_r| { total: 4 } }
		e.presenter.send(:sport).define_singleton_method(:outings_table) { |_e, _o, edit:| { rows: :outings } }
		assert_equal({ rows: :outings, controller: "outings" },
								e.presenter.send(:roster_table, view_double, edit: false))
	end

	test "roster_table falls back to stats_table without outings" do
		e = build_match
		e.presenter.send(:sport).define_singleton_method(:match_outings) { |_r| nil }
		e.presenter.send(:sport).define_singleton_method(:stats_table) { |_e, edit:| { rows: :stats } }
		assert_equal({ rows: :stats }, e.presenter.send(:roster_table, view_double, edit: false))
	end

	private

		def view_double
			@view_double ||= Class.new do
				def label_item(value, **) = { kind: :label,  value: }
				def gap_item(size = 1)    = { kind: :gap,    size: }
				def string_item(value)    = { kind: :string, value: }
			end.new
		end
end
