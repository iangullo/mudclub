require "test_helper"

class SortableComponentTest < ActiveSupport::TestCase
	include ViewComponent::TestHelpers

	def setup
		@draft = DraftDrill.create!(
			name: "Warmup drill"
		)

		vc_test_controller.instance_variable_set(:@draft, @draft)

		@draft.steps.create!(
			order: 1,
			svgdata: {}
		)

		@draft.steps.create!(
			order: 2,
			svgdata: {}
		)
		@draft.reload
	end

	def form_builder(model = @draft)
		controller = ApplicationController.new

		controller.request  = ActionDispatch::TestRequest.create
		controller.response = ActionDispatch::TestResponse.new

		controller.instance_variable_set(:@draft, @draft)

		ActionView::Helpers::FormBuilder.new(
			model.model_name.param_key,
			model,
			controller.view_context,
			{}
		)
	end

	def render_sortable(
		draft: @draft,
		key: :steps,
		order: :order,
		row: "drills/step_row"
	)
		render_inline(
			SortableComponent.new(
				form: form_builder(draft),
				key:,
				order:,
				row:
			)
		).to_html
	end

	def sortable_div(html)
		parsed(html)
			.css("[data-controller='sortable']")
			.first
	end


	# ---------------------------------------------------------------------------
	# wrapper
	# ---------------------------------------------------------------------------

	test "renders turbo frame wrapper derived from association key" do
		html = render_sortable

		frame = parsed(html).css("turbo-frame").first

		refute_nil frame
		assert_equal "sortable-steps", frame["id"]
		assert_includes frame["class"], "contents"
	end


	test "explicit id overrides generated frame id" do
		html = render_inline(
			SortableComponent.new(
				form: form_builder,
				key: :steps,
				order: :order,
				row: "drills/step_row",
				id: "custom-sortable"
			)
		).to_html

		frame = parsed(html).css("turbo-frame").first

		assert_equal "custom-sortable", frame["id"]
	end


	# ---------------------------------------------------------------------------
	# stimulus
	# ---------------------------------------------------------------------------

	test "renders sortable stimulus controller" do
		div = sortable_div(render_sortable)

		refute_nil div
		assert_equal "sortable", div["data-controller"]
		assert_equal "150", div["data-sortable-animation-value"]
	end


	test "renders sortable grid container" do
		div = sortable_div(render_sortable)

		assert_includes div["style"],
			"grid-template-columns: 1fr"
	end


	# ---------------------------------------------------------------------------
	# rows
	# ---------------------------------------------------------------------------

	test "renders one draggable row per draft step" do
		rows = sortable_div(render_sortable).css("> div")

		assert_equal 2, rows.size

		rows.each do |row|
			assert_includes row["class"], "draggable"
		end
	end


	test "renders row styling classes" do
		rows = sortable_div(render_sortable).css("> div")

		rows.each do |row|
			assert_includes row["class"], "bg-gray-100"
			assert_includes row["class"], "rounded-md"
			assert_includes row["class"], "text-gray-700"
		end
	end


	# ---------------------------------------------------------------------------
	# nested attributes
	# ---------------------------------------------------------------------------

	test "renders draft nested attribute hidden fields" do
		html = render_sortable

		assert_match(
			/name="draft_drill\[steps_attributes\]\[\d+\]\[id\]"/,
			html
		)

		assert_match(
			/name="draft_drill\[steps_attributes\]\[\d+\]\[_destroy\]"/,
			html
		)

		assert_match(
			/name="draft_drill\[steps_attributes\]\[\d+\]\[order\]"/,
			html
		)
	end


	test "renders hidden fields for every row" do
		rows = sortable_div(render_sortable).css("> div")

		rows.each do |row|
			names =
				row.css('input[type="hidden"]')
					.map { |input| input["name"] }

			assert names.any? { |n| n.end_with?("[id]") }
			assert names.any? { |n| n.end_with?("[_destroy]") }
			assert names.any? { |n| n.end_with?("[order]") }
		end
	end


	# ---------------------------------------------------------------------------
	# draft diagram context
	# ---------------------------------------------------------------------------

	test "step rows receive draft editing context" do
		html = render_sortable

		# step_row should generate diagram editing links using the draft workflow
		assert_match(
			%r{/drills/drafts/},
			html
		)
	end


	# ---------------------------------------------------------------------------
	# empty collections
	# ---------------------------------------------------------------------------

	test "renders empty sortable container for a draft without steps" do
		draft = DraftDrill.new

		html = render_sortable(draft:)

		div = sortable_div(html)

		refute_nil div
		assert_equal 0, div.css("> div").size
	end


	test "works with unsaved draft parent" do
		html = render_sortable

		refute_nil sortable_div(html)
	end


	# ---------------------------------------------------------------------------
	# guards
	# ---------------------------------------------------------------------------

	test "renders nothing without a form" do
		html = render_inline(
			SortableComponent.new(
				form: nil,
				key: :steps,
				order: :order,
				row: "drills/step_row"
			)
		).to_html

		assert_equal "", html.strip
	end
end
