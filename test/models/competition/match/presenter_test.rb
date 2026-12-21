require "test_helper"

class Competition::Match::PresenterTest < ActiveSupport::TestCase
	test "form_cols is 2" do
		assert_equal 2, build_match.presenter.form_cols
	end

	test "show_fields returns the match layout" do
		e     = persisted_match
		frags = e.presenter.show_fields(policy: policy_double)

		assert_kind_of Array, frags
		assert frags.any? { |row| row.any? { |f| f.is_a?(Hash) && f[:kind] == :side_cell } },
		       "expected at least one :side_cell (team name row)"
	end

	test "form_fields returns the editable match layout" do
		e     = persisted_match
		frags = e.presenter.form_fields(policy: policy_double, new: false)

		assert_kind_of Array, frags
		assert frags.any? { |row| row.any? { |f| f.is_a?(Hash) && f[:kind] == :number_box } },
		       "expected at least one :number_box (editable period score)"
	end

	test "roster_table uses outings when match_outings returns a config" do
		e = persisted_match
		e.presenter.send(:sport).define_singleton_method(:match_outings) { |_r| { total: 4 } }
		e.presenter.define_singleton_method(:outings_table) { |*_a, **_kw| { rows: :outings, controller: "outings" } }

		assert_equal({ rows: :outings, controller: "outings" },
		             e.presenter.roster_table(edit: false))
	end

	test "roster_table falls back to stats_table without outings" do
		e = persisted_match
		e.presenter.send(:sport).define_singleton_method(:match_outings) { |_r| nil }
		e.presenter.define_singleton_method(:stats_table) { |edit:, cal: nil, rdx: nil| { rows: :stats } }

		assert_equal({ rows: :stats }, e.presenter.roster_table(edit: false, cal: nil))
	end

	private
		def policy_double
			@policy_double ||= Class.new do
				def export?     = false
				def attendance? = false
				def copy?       = false
			end.new
		end
end
