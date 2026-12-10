require "test_helper"

class DrillTest < ActiveSupport::TestCase
	setup do
		@coach    = Coach.first || Coach.create!(club: clubs(:mudclub), name: "Test Coach")
		@sport    = Basketball.find_or_create_by!(name: "basketball")
		@category = Training::DrillCategory.create!(name: "Shooting", sport: @sport.generic)
	end

	test "validates presence of name and formats nice_string" do
		invalid = Training::Drill.new(sport: @sport.generic, category: @category, coach: nil)
		refute invalid.valid?
		assert invalid.errors[:name].any?

		drill = Training::Drill.create!(name: "3-Man Weave", sport: @sport.generic, category: @category, coach: @coach)
		assert_equal "#{@category.name} | 3-Man Weave", drill.nice_string
	end

	test "search and filter scope drills by name, category, and skill" do
		skill = Training::Skill.create!(concept: "Pick and Roll")
		d1 = Training::Drill.create!(name: "High Ball Screen", sport: @sport.generic, category: @category, skills: [ skill ], coach: @coach)
		d2 = Training::Drill.create!(name: "Box Out Rebound", sport: @sport.generic, category: @category, coach: @coach)

		assert_includes Training::Drill.search("Screen"), d1
		refute_includes Training::Drill.search("Screen"), d2

		assert_includes Training::Drill.search("s Pick"), d1
		refute_includes Training::Drill.search("s Pick"), d2

		filtered = Training::Drill.filter({ "name" => "Box", "category_id" => @category.id.to_s })
		assert_includes filtered, d2
		refute_includes filtered, d1
	end
end
