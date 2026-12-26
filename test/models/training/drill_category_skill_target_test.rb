require "test_helper"

class DrillCategorySkillTargetTest < ActiveSupport::TestCase
	setup do
		@coach = Coach.first || Coach.create!(club: clubs(:mudclub), name: "Test Coach")
		@sport = Basketball.find_or_create_by!(name: "basketball")
	end

	test "Training::DrillCategory titleizes name on save and fetch finds or creates" do
		cat = Training::DrillCategory.fetch("ball handling", sport: @sport.generic)
		assert_equal "Ball Handling", cat.name
		assert_equal cat, Training::DrillCategory.fetch("ball handling", sport: @sport.generic)
	end

	test "Training::Skill.fetch resolves by id or concept search" do
		skill = Training::Skill.create!(concept: "Eurostep")
		assert_equal skill, Training::Skill.fetch({ id: skill.id })
		assert_equal skill, Training::Skill.fetch({ concept: "Euro" })
	end

	test "Training::Target.passed deduplicates concepts while preserving _destroy entries" do
		passed = Training::Target.passed({
			"0" => { target_attributes: { concept: "Spacing" } },
			"1" => { target_attributes: { concept: "Spacing" } },
			"2" => { _destroy: "1", target_attributes: { concept: "Spacing" } }
		})

		assert_equal 2, passed.size
	end
end
