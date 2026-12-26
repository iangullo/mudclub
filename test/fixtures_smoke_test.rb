require "test_helper"

class FixturesSmokeTest < ActiveSupport::TestCase
	EXPECTED = {
		Sport:    1,
		Season:   2,
		Location: 3,
		Club:     4,
		Category: 3,
		Division: 2,
		Person:   3,
		User:     2,
		Training::Drill  => 2,
		Team:     5,
		Calendar::Event  => 4,
		Training::Task   => 2,
		Training::Step   => 2,
		Training::Skill  => 2,
		Training::Target => 3
	}.freeze

	test "all fixtures load with the expected counts" do
		EXPECTED.each do |key, expected|
			model  = key.to_s.constantize
			actual = model.count
			assert_equal expected, actual,
			"expected #{expected} #{model.name} rows, got #{actual}"
		end
	end
end
