# test/models/training/draft_step_test.rb
require "test_helper"

class DraftStepTest < ActiveSupport::TestCase
	fixtures :sports, :drill_categories

	setup do
		@author = Person.create!(
			name: "Tmp", surname: "Author", birthday: 30.years.ago.to_date
		)
		@draft = Training::DraftDrill.create!(
			sport:    sports(:basketball),
			author:   @author,
			name:     "Tmp",
			category: drill_categories(:warmup)
		)
	end

	# Minimal valid SVG payload — reused across structure tests
	def valid_svgdata
		{
			"symbols" => [ {
				"id"        => "sym-1",
				"symbol_id" => "basketball.object.ball.default",
				"x"         => 100,
				"y"         => 200,
				"fill"      => "#ffffff",
				"stroke"    => "#000000"
			} ],
			"paths" => [ {
				"id"     => "path-1",
				"points" => [ [ 10, 20 ], [ 30, 40 ] ],
				"curve"  => false,
				"style"  => "solid",
				"ending" => "arrow",
				"stroke" => "#FF0000"
			} ]
		}
	end

	def unidentified_draft(**overrides)
		attrs = { sport: sports(:basketball), author: @author,
		          name: "Tmp", category: drill_categories(:warmup) }.merge(overrides)
		Training::DraftDrill.create!(attrs)
	end

	# ==================================================================
	# draft_prerequisites_met (on: :create only)
	# ==================================================================

	test "rejects creation when the draft has no name" do
		@draft.update_column(:name, nil)
		step = @draft.steps.build(order: 1)

		refute step.valid?
		assert_includes step.errors[:base].join, "mandatory"
	end

	test "rejects creation when the draft has no category" do
		draft = Training::DraftDrill.new(
			sport:  sports(:basketball),
			author: @author,
			name:   "Tmp"
			# no category_id
		)

		refute draft.identified?,   "prerequisite check"
		refute draft.steps.build(order: 1).valid?,
			"steps cannot be added to a draft without a category"
	end

	test "rejects creation when the draft has no sport" do
		@draft.update_column(:sport_id, nil)
		step = @draft.steps.build(order: 1)

		refute step.valid?
	end

	test "accepts creation when the draft is identified" do
		assert @draft.steps.build(order: 1).valid?
	end

	test "does not block update when the draft's prerequisites regress" do
		step = @draft.steps.create!(order: 1)
		@draft.update_column(:name, nil)

		step.explanation = "still editable"
		assert step.valid?, "on: :create must not apply on update"
	end

	# ==================================================================
	# Order validations (inherited from StepLike)
	# ==================================================================

	test "steps.build auto-assigns order from the callback" do
		@draft.steps.create!(order: 1)
		step = @draft.steps.build

		assert_equal 2, step.order,
			"after_initialize must compute order when the FK is set via the association"
	end

	test "requires order to be present when not auto-assigned" do
		step = @draft.steps.build
		step.order = nil   # undo the callback's assignment

		refute step.valid?
		assert step.errors.details[:order].any? { |d| d[:error] == :blank }
	end

	test "requires order to be a positive integer" do
		assert_raises(ActiveRecord::RecordInvalid) { @draft.steps.create!(order: 0) }
		assert_raises(ActiveRecord::RecordInvalid) { @draft.steps.create!(order: -1) }
		assert_raises(ActiveRecord::RecordInvalid) { @draft.steps.create!(order: "abc") }
	end

	test "rejects duplicate order within the same draft" do
		@draft.steps.create!(order: 1)

		dupe = @draft.steps.build(order: 1)
		refute dupe.valid?
		assert_includes dupe.errors.details[:order].map { |d| d[:error] }, :taken,
			"duplicate order must be rejected regardless of locale"
	end

	test "allows the same order in different drafts" do
		other = unidentified_draft(name: "Other")
		@draft.steps.create!(order: 1)

		assert other.steps.build(order: 1).valid?
	end

	test "does not count itself as a conflict on update" do
		step = @draft.steps.create!(order: 1)
		step.explanation = "edited"

		assert step.valid?
	end

	# ==================================================================
	# svgdata_structure validation
	# ==================================================================

	test "allows nil svgdata" do
		assert @draft.steps.build(order: 1, svgdata: nil).valid?
	end

	test "rejects non-hash svgdata" do
		step = @draft.steps.build(order: 1, svgdata: "not a hash")

		refute step.valid?
		assert_includes step.errors[:svgdata], "must be a hash"
	end

	test "accepts well-formed svgdata" do
		step = @draft.steps.build(order: 1, svgdata: valid_svgdata)
		assert step.valid?, step.errors.full_messages.join(", ")
	end

	test "rejects svgdata whose symbols is not an array" do
		step = @draft.steps.build(order: 1, svgdata: { "symbols" => "bad" })

		refute step.valid?
		assert_includes step.errors[:svgdata].join, "'symbols' must be an array"
	end

	test "rejects symbols missing symbol_id" do
		data = valid_svgdata
		data["symbols"][0].delete("symbol_id")

		step = @draft.steps.build(order: 1, svgdata: data)
		refute step.valid?
		assert_includes step.errors[:svgdata].join, "must have a 'symbol_id'"
	end

	test "rejects symbols with non-numeric position" do
		data = valid_svgdata
		data["symbols"][0]["x"] = "not numeric"

		step = @draft.steps.build(order: 1, svgdata: data)
		refute step.valid?
		assert_includes step.errors[:svgdata].join, "numeric"
	end

	test "rejects invalid hex color format" do
		data = valid_svgdata
		data["symbols"][0]["fill"] = "not-a-hex-color"

		step = @draft.steps.build(order: 1, svgdata: data)
		refute step.valid?
		assert_includes step.errors[:svgdata].join, "hex color"
	end

	test "rejects paths whose points are malformed" do
		data = valid_svgdata
		data["paths"][0]["points"] = "not points"

		step = @draft.steps.build(order: 1, svgdata: data)
		refute step.valid?
		assert_includes step.errors[:svgdata].join, "'points' array"
	end

	test "rejects symbols entries that are not hashes" do
		step = @draft.steps.build(order: 1, svgdata: { "symbols" => [ "marker" ] })

		refute step.valid?
		assert_includes step.errors[:svgdata].join, "each symbol must be an object"
		# Should not have raised NoMethodError
	end

	test "rejects paths entries that are not hashes" do
			step = @draft.steps.build(order: 1, svgdata: { "paths" => [ "line" ] })

			refute step.valid?
			assert_includes step.errors[:svgdata].join, "each path must be an object"
	end

	test "rejects nil entries inside symbols" do
			step = @draft.steps.build(order: 1, svgdata: { "symbols" => [ nil ] })

			refute step.valid?
			assert_includes step.errors[:svgdata].join, "each symbol must be an object"
	end

	test "rejects a mix of valid and invalid entries without crashing" do
			data = valid_svgdata
			data["paths"] = [ data["paths"][0], "not a hash", data["paths"][0] ]

			step = @draft.steps.build(order: 1, svgdata: data)
			refute step.valid?

			errors = step.errors[:svgdata]
			assert errors.any? { |e| e.include?("each path must be an object") },
					"the bad entry must be reported"
			# And the two valid entries must not have added their own errors
			refute errors.any? { |e| e.include?("must have a 'points' array") },
					"valid entries must still validate cleanly"
	end

	# ==================================================================
	# initialize_new_step (after_initialize callback)
	# ==================================================================

	test "auto-assigns order 1 for the first step when only draft_drill_id is set" do
		step = Training::DraftStep.new(draft_drill_id: @draft.id)
		assert_equal 1, step.order
	end

	test "auto-assigns order N+1 when prior steps exist" do
		@draft.steps.create!(order: 1)
		@draft.steps.create!(order: 2)

		step = Training::DraftStep.new(draft_drill_id: @draft.id)
		assert_equal 3, step.order
	end

	test "respects an explicitly-passed order" do
		step = Training::DraftStep.new(order: 42, draft_drill_id: @draft.id)
		assert_equal 42, step.order
	end

	test "copies svgdata from the last active step when order is not passed" do
		@draft.steps.create!(order: 1, svgdata: valid_svgdata)

		step = Training::DraftStep.new(draft_drill_id: @draft.id)
		assert_equal valid_svgdata, step.svgdata
	end

	test "skips destroyed steps when copying svgdata" do
		first = { "symbols" => [], "paths" => [] }
		last  = valid_svgdata

		@draft.steps.create!(order: 1, svgdata: first)
		ghost = @draft.steps.create!(order: 2, svgdata: last)
		ghost.mark_for_destruction

		# Pass the parent object (not just its id) so the callback iterates
		# the same in-memory collection where mark_for_destruction was set.
		# draft_drill_id: would trigger a fresh DB load, losing the flag.
		step = Training::DraftStep.new(draft_drill: @draft)

		refute_equal last, step.svgdata,
			"a step marked for destruction is not the last active one"
		assert_equal first, step.svgdata,
			"the first step's svgdata should have been inherited"
	end

	# NOTE — see "Bug worth noting" below. Current behaviour: passing an
	# explicit order short-circuits the callback before svgdata is copied.
	test "does not copy svgdata when order is explicitly passed (current behaviour)" do
		@draft.steps.create!(order: 1, svgdata: valid_svgdata)

		step = @draft.new_step_placeholder
		assert_nil step.svgdata,
			"explicit order short-circuits initialize_new_step before svgdata copy"
	end

	# ==================================================================
	# passed class method
	# ==================================================================

	test "passed deduplicates identical step hashes" do
		params = {
			"0" => { "order" => 1 },
			"1" => { "order" => 2 },
			"2" => { "order" => 1 }   # duplicate of "0"
		}

		result = Training::DraftStep.passed(params)
		assert_equal 2, result.length
	end

	test "passed preserves distinct step hashes" do
		params = {
			"0" => { "order" => 1, "explanation" => "first" },
			"1" => { "order" => 2, "explanation" => "second" }
		}

		result = Training::DraftStep.passed(params)
		assert_equal 2, result.length
	end

	# ==================================================================
	# owner
	# ==================================================================

	test "owner returns the parent draft" do
		step = @draft.steps.create!(order: 1)
		assert_equal @draft, step.send(:owner)
	end

	# ==================================================================
	# copy_children!
	# ==================================================================

	test "copy_children! copies the explanation body" do
		src  = @draft.steps.create!(order: 1)
		src.update!(explanation: "original content")
		dest = @draft.steps.create!(order: 2)

		dest.send(:copy_children!, src, dest)

		assert_includes dest.explanation.body.to_s, "original content"
	end

	test "copy_children! copies the diagram attachment" do
		src = @draft.steps.create!(order: 1)
		src.diagram.attach(
			io:           StringIO.new("fake image"),
			filename:     "court.png",
			content_type: "image/png"
		)
		dest = @draft.steps.create!(order: 2)

		dest.send(:copy_children!, src, dest)

		assert dest.diagram.attached?
		assert_equal src.diagram.blob, dest.diagram.blob
	end

	test "copy_children! purges the destination diagram when the source has none" do
		dest = @draft.steps.create!(order: 1)
		dest.diagram.attach(
			io:           StringIO.new("fake image"),
			filename:     "court.png",
			content_type: "image/png"
		)
		src = @draft.steps.create!(order: 2)   # no diagram

		dest.send(:copy_children!, src, dest)

		refute dest.diagram.attached?
	end
end
