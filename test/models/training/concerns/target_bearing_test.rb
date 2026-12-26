# test/models/training/concerns/has_targets_test.rb

require "test_helper"

class TargetBearingTest < ActiveSupport::TestCase
	def drill
		drills(:warmup)
	end

	def passing
		targets(:passing)
	end

	# ===============================================================
	# fetch
	# ===============================================================

	test "fetch finds existing record" do
		original = drill.drill_targets.first

		found = Training::DrillTarget.fetch(id: original.id)

		assert_equal original, found
	end

	test "fetch builds new record" do
		record = Training::DrillTarget.fetch(
			target_attributes: {
				concept: "Transition",
				focus: "offense",
				aspect: "collective"
			}
		)

		assert_predicate record, :new_record?
		assert_equal "Transition", record.target.concept
		assert_equal "offense", record.target.focus
		assert_equal "collective", record.target.aspect
	end

	# ===============================================================
	# sanitize
	# ===============================================================

	test "sanitize removes duplicate concepts" do
		rows = {
			"1" => {
				target_attributes: {
					concept: "Passing",
					focus: "offense",
					aspect: "collective"
				}
			},
			"2" => {
				target_attributes: {
					concept: "Passing",
					focus: "offense",
					aspect: "collective"
				}
			}
		}

		result = Training::DrillTarget.sanitize(rows)

		assert_equal 1, result.size
	end

	test "sanitize keeps destroyed duplicate" do
		rows = {
			"1" => {
				target_attributes: {
					concept: "Passing",
					focus: "offense",
					aspect: "collective"
				}
			},
			"2" => {
				_destroy: "1",
				target_attributes: {
					concept: "Passing",
					focus: "offense",
					aspect: "collective"
				}
			}
		}

		result = Training::DrillTarget.sanitize(rows)

		assert_equal 2, result.size
		assert_equal "1", result.last[:_destroy]
	end

	test "sanitize removes blank rows" do
		rows = {
			"1" => {
				target_attributes: {
					concept: ""
				}
			}
		}

		assert_empty Training::DrillTarget.sanitize(rows)
	end

	# ===============================================================
	# synchronize_from_params
	# ===============================================================
	test "synchronize_from_params creates missing target" do
		params = drill.drill_targets.each_with_index.to_h do |dt, i|
			[
				i.to_s,
				{
					id: dt.id,
					priority: dt.priority,
					target_attributes: {
						id: dt.target.id,
						concept: dt.target.concept,
						focus: dt.target.focus,
						aspect: dt.target.aspect
					}
				}
			]
		end

		params[params.size.to_s] = {
			target_attributes: {
				concept: "__BrandNewTarget__",
				focus: "offense",
				aspect: "collective"
			}
		}

		assert_difference -> { Training::Target.count }, +1 do
			assert_difference -> { drill.drill_targets.count }, +1 do
				Training::DrillTarget.synchronize_from_params(
					collection: drill.drill_targets,
					params: params
				) do |record|
					record.drill = drill
				end
			end
		end

		target = Training::Target.find_by(concept: "__BrandNewTarget__")

		assert_not_nil target
		assert_equal "offense", target.focus
		assert_equal "collective", target.aspect

		assert_includes drill.reload.targets, target
	end

	test "synchronize_from_params binds existing Target to new drill target" do
		params = drill.drill_targets.each_with_index.to_h do |dt, i|
			[
				i.to_s,
				{
					id: dt.id,
					priority: dt.priority,
					target_attributes: {
						id: dt.target.id,
						concept: dt.target.concept,
						focus: dt.target.focus,
						aspect: dt.target.aspect
					}
				}
			]
		end

		params[params.size.to_s] = {
			target_attributes: {
				concept: "Passing",
				focus: "offense",
				aspect: "collective"
			}
		}

		assert_difference -> { drill.drill_targets.count }, +1 do
			Training::DrillTarget.synchronize_from_params(
				collection: drill.drill_targets,
				params: params
			) do |record|
				record.drill = drill
			end
		end

		target = drill.reload.drill_targets.last

		assert_equal "Passing", target.target.concept
		assert_equal "offense", target.target.focus
		assert_equal "collective", target.target.aspect
		assert_equal drill, target.drill
	end

	test "synchronize_from_params removes deleted target" do
		target = drill.drill_targets.first

		params = {
			"0" => {
				id: target.id,
				_destroy: "1",
				target_attributes: {
					id: target.target.id,
					concept: target.target.concept,
					focus: target.target.focus,
					aspect: target.target.aspect
				}
			}
		}

		Training::DrillTarget.synchronize_from_params(
			collection: drill.drill_targets,
			params: params
		)

		refute Training::DrillTarget.exists?(target.id)
	end

	test "synchronize_from_params is idempotent" do
		params = drill.drill_targets.each_with_index.to_h do |target, i|
			[
				i.to_s,
				{
					id: target.id,
					target_attributes: {
						id: target.target.id,
						concept: target.target.concept,
						focus: target.target.focus,
						aspect: target.target.aspect
					}
				}
			]
		end

		Training::DrillTarget.synchronize_from_params(
			collection: drill.drill_targets,
			params: params
		)

		first = drill.reload.drill_targets.pluck(
			:id,
			:priority,
			:target_id
		)

		Training::DrillTarget.synchronize_from_params(
			collection: drill.drill_targets,
			params: params
		)

		second = drill.reload.drill_targets.pluck(
			:id,
			:priority,
			:target_id
		)

		assert_equal first, second
	end
end
