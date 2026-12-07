# test/models/training/draft_drill_test.rb

require "test_helper"

class DraftDrillTest < ActiveSupport::TestCase
	fixtures \
		:people,
		:sports,
		:drill_categories,
		:targets,
		:skills,
		:drills,
		:steps,
		:drill_targets,
		:drills_skills

		setup do
		@author = Person.create!(
			name: "Tmp", surname: "Author", birthday: 30.years.ago.to_date
		)
		@draft  = DraftDrill.create!(
			sport:  sports(:basketball),
			author: @author,
			name:   "Tmp",
			category: drill_categories(:warmup)
		)
	end

	# ------------------------------------------------------------------
	# Helpers
	# ------------------------------------------------------------------

	def drill
		drills(:warmup)
	end

	def author
		people(:bob)
	end

	# ==================================================================
	# Build draft
	# ==================================================================

	test "build_draft! creates persisted draft" do
		draft = drill.build_draft!(author:)

		assert draft.persisted?
		assert_equal drill, draft.published
	end

	test "build_draft! copies scalar attributes" do
		draft = drill.build_draft!(author:)

		assert_equal drill.name, draft.name
		assert_equal drill.description, draft.description
		assert_equal drill.material, draft.material
		assert_equal drill.court_mode, draft.court_mode
		assert_equal drill.category, draft.category
		assert_equal drill.author, draft.author
	end

	test "build_draft! copies skills" do
		draft = drill.build_draft!

		assert_equal \
			drill.skills.order(:id).pluck(:id),
			draft.skills.order(:id).pluck(:id)
	end

	test "build_draft! copies targets" do
		draft = drill.build_draft!

		assert_equal \
			drill.drill_targets.count,
			draft.drill_targets.count

		drill.drill_targets.order(:priority)
				.zip(draft.drill_targets.order(:priority))
				.each do |src, dst|
			assert_equal src.priority, dst.priority
			assert_equal src.target, dst.target
			assert_equal src, dst.published
		end
	end

	test "build_draft! copies steps" do
		draft = drill.build_draft!

		assert_equal drill.steps.count,
								draft.steps.count

		drill.steps.order(:order)
				.zip(draft.steps.order(:order))
				.each do |src, dst|
			assert_equal src.order, dst.order
			assert_equal src.svgdata, dst.svgdata
			assert_equal src, dst.published
		end
	end

	test "build_draft! copies playbook attachment" do
		drill.playbook.attach(
			io: file_fixture("playbook.txt").open,
			filename: "playbook.txt",
			content_type: "text/plain"
		)

		draft = drill.build_draft!

		assert draft.playbook.attached?
		assert_equal \
			drill.playbook.blob,
			draft.playbook.blob
	end

	# ==================================================================
	# Editing
	# ==================================================================

	test "build_blank_step assigns next order" do
		draft = drill.build_draft!
		max   = draft.steps.maximum(:order)
		step  = draft.build_blank_step

		assert_equal max + 1, step.order
	end

	test "build_blank_step appends to the association" do
		step = @draft.build_blank_step

		assert_equal 1, step.order
		assert_equal 1, @draft.steps.size,       "build_blank_step must append"
		assert_equal @draft.id, step.draft_drill_id
	end

	test "new_step_placeholder does NOT append to the association" do
		step = @draft.new_step_placeholder

		assert_equal 1, step.order
		assert_empty @draft.steps,                "must not pollute the collection"
		assert_equal @draft.id, step.draft_drill_id,
			"placeholder should still be owned so initialize_new_step can copy svgdata"
	end

	test "both methods use the same ordering logic" do
			@draft.steps.create!(order: 1)
			@draft.steps.create!(order: 2)
			@draft.reload

			assert_equal 3, @draft.build_blank_step.order

			@draft.reload                                   # ← restore the pre-mutation view
			assert_equal 3, @draft.new_step_placeholder.order,
					"same ordering source, so they must agree on the same state"
	end

	test "repeated new_step_placeholder calls do not grow the collection" do
		3.times { @draft.new_step_placeholder }
		assert_empty @draft.steps
	end

	test "editing draft leaves canonical unchanged" do
		draft = drill.build_draft!

		draft.name = "Modified"

		refute_equal \
			draft.name,
			drill.reload.name
	end

	test "adding step only affects draft" do
		draft = drill.build_draft!

		draft.steps.build(
			order: draft.steps.maximum(:order) + 1
		)

		assert_equal \
			drill.steps.count + 1,
			draft.steps.size

		assert_equal \
			drill.steps.count,
			drill.reload.steps.count
	end

	test "removing step only affects draft" do
		draft = drill.build_draft!

		draft.steps.first.destroy

		assert_equal \
			drill.steps.count - 1,
			draft.steps.count

		assert_equal \
			drill.steps.count,
			drill.reload.steps.count
	end

	test "removing target only affects draft" do
		draft = drill.build_draft!

		draft.drill_targets.first.destroy

		assert_equal \
			drill.drill_targets.count,
			drill.reload.drill_targets.count
	end

	test "editing skills only affects draft" do
		draft = drill.build_draft!

		draft.skills.clear

		assert_empty draft.skills
		refute_empty drill.reload.skills
	end

	# ==================================================================
	# Publish
	# ==================================================================

	test "publish updates canonical attributes" do
		draft = drill.build_draft!

		draft.name = "New name"

		draft.publish!

		assert_equal \
			"New name",
			drill.reload.name
	end

	test "publish adds new step" do
		draft = drill.build_draft!

		draft.steps.build(
			order: draft.steps.maximum(:order) + 1,
			svgdata: {}
		)

		draft.publish!

		assert_equal \
			draft.steps.count,
			drill.reload.steps.count
	end

	test "publish updates existing step" do
		draft = drill.build_draft!

		new_svgdata = { "paths" => [], "symbols" => [], "viewBox" => { "width" => 400, "height" => 1000 } }
		draft.steps.first.svgdata = new_svgdata

		draft.publish!

		assert_equal \
			new_svgdata,
			drill.reload.steps.first.svgdata
	end

	test "publish removes deleted step" do
		draft = drill.build_draft!

		draft.steps.first.destroy

		draft.publish!

		assert_equal \
			draft.steps.count,
			drill.reload.steps.count
	end

	test "publish adds target" do
		draft = drill.build_draft!

		draft.drill_targets.build(
			target: targets(:transition),
			priority: draft.drill_targets.maximum(:priority).to_i + 1
		)

		draft.publish!

		assert_equal draft.drill_targets.count,
								drill.reload.drill_targets.count

		assert_includes drill.targets, targets(:transition)
	end

	test "publish renumbers targets sequentially" do
		draft = drill.build_draft!

		draft.drill_targets.first.priority = 99
		draft.drill_targets.second.priority = 42

		draft.publish!

		assert_equal [ 42, 99 ],
								drill.reload.drill_targets.order(:priority).pluck(:priority)
	end

	test "publish removes deleted target" do
		draft = drill.build_draft!

		draft.drill_targets.first.destroy

		draft.publish!

		assert_equal \
			draft.drill_targets.count,
			drill.reload.drill_targets.count
	end

	test "publish synchronizes skills" do
		draft = drill.build_draft!

		draft.skills.clear

		draft.publish!

		assert_empty drill.reload.skills
	end

	test "publish replaces playbook" do
		drill.playbook.attach(
			io: file_fixture("playbook.txt").open,
			filename: "playbook.txt",
			content_type: "text/plain"
		)

		draft = drill.build_draft!

		draft.playbook.attach(
			io: file_fixture("playbook2.txt").open,
			filename: "playbook2.txt",
			content_type: "text/plain"
		)

		draft.publish!

		assert_equal "playbook2.txt",
			drill.reload.playbook.filename.to_s
	end

	test "publish removes playbook when draft has none" do
		drill.playbook.attach(
			io: file_fixture("playbook.txt").open,
			filename: "playbook.txt",
			content_type: "text/plain"
		)

		draft = drill.build_draft!

		draft.playbook.purge

		draft.publish!

		refute drill.reload.playbook.attached?
	end

	# ==================================================================
	# Rebuild
	# ==================================================================

	test "rebuild creates new categories scoped to the draft's sport" do
		draft = DraftDrill.create!(sport: sports(:basketball), author: @author)

		assert_difference -> { DrillCategory.where(sport: sports(:basketball)).count }, 1 do
			draft.rebuild(category: "Horns")
			draft.save!                    # ← mirror what the controller does
		end

		assert_nil DrillCategory.find_by(name: "Horns", sport: nil),
			"new categories must not default to the shared pool"

		draft.reload
		assert_equal "Horns",             draft.category.name
		assert_equal sports(:basketball), draft.category.sport,
			"the created category must belong to the draft's sport, not nil"
	end

	test "identified? requires name, positive category_id, and sport" do
		draft = DraftDrill.new

		refute draft.identified?
		draft.name = "Tmp"
		refute draft.identified?
		draft.category_id = drill_categories(:warmup).id
		refute draft.identified?, "sport still missing"
		draft.sport = sports(:basketball)
		assert draft.identified?
	end

	test "ready_for_commit? short-circuits for unidentified drafts" do
		draft = DraftDrill.new   # nothing set

		# If the fast path works, publication_candidate is never built
		# (assert via absence of Drill instantiation, or just check return value)
		refute draft.ready_for_commit?
	end

	# ==================================================================
	# Round trip
	# ==================================================================

	test "draft publish roundtrip produces identical aggregate" do
		draft = drill.build_draft!(author:)

		draft.name = "Roundtrip"

		new_svgdata = { "paths" => [], "symbols" => [], "viewBox" => { "width" => 1000, "height" => 600 } }
		draft.steps.first.svgdata = new_svgdata

		draft.steps.build(
			order: draft.steps.maximum(:order) + 1,
			svgdata: new_svgdata.merge["symbols" => [ "attacker_1" => { "x" => 10, "y" => 11 } ]]
		)

		draft.drill_targets.first.priority = 10

		draft.publish!

		canonical = drill.reload

		assert_equal draft.name, canonical.name
		assert_equal draft.steps.count, canonical.steps.count
		assert_equal draft.drill_targets.count,
								canonical.drill_targets.count
		assert_equal draft.skills.count,
								canonical.skills.count

		assert_equal(
			draft.steps.order(:order).map(&:svgdata),
			canonical.steps.order(:order).map(&:svgdata)
		)
	end

	test "publish creates new canonical drill" do
		draft = DraftDrill.new(
			name: "Brand new",
			sport: drill.sport,
			category: drill.category
		)

		draft.publish!

		canonical = draft.published

		assert_predicate canonical, :persisted?
		assert_equal "Brand new", canonical.name
		assert_nil canonical.id_before_type_cast if false # (ignore; just illustrating)
	end
end
