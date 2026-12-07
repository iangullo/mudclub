require "test_helper"

class DrillsHelperTest < ActionView::TestCase
	include DrillsHelper

	FakeDrill = Struct.new(:steps, :court_key, :court_mode)

	test "drill_show_steps returns empty when there are no steps" do
		@drill = FakeDrill.new([], "half_off", 1)

		assert_equal [ [] ], drill_show_steps
	end

	test "drill_show_steps uses court_key" do
		steps = [ Object.new ]

		@drill = FakeDrill.new(steps, "half_off", 1)

		component = drill_show_steps.first.first

		assert_equal :steps, component[:kind]
		assert_same steps, component[:steps]
		assert_equal "half_off", component[:court]
	end
end
