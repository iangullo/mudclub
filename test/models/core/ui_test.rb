require "test_helper"

class UITest < ActiveSupport::TestCase
	test "resolves known UI concepts dynamically and caches constant classes" do
		UI::CONCEPTS.each_key do |concept|
			next if Object.const_defined?(concept)

			klass = UI.const_get(concept)
			assert klass < UI::Base, "Expected UI::#{concept} to inherit from UI::Base"
			assert_same klass, UI.const_get(concept)
		end
	end

	test "raises NameError for unknown UI constants" do
		assert_raises(NameError) { UI::NonExistentConcept }
	end

	test "header_start builds header icon, title, and optional subtitle rows" do
		rows = UI.header_start(icon: "logo.svg", title: "Main Title", subtitle: "Sub", cols: 3)

		assert_equal 2, rows.size
		assert_equal({ kind: :header_icon, icon: "logo.svg" }, rows[0][0])
		assert_equal({ kind: :title, value: "Main Title", cols: 3 }, rows[0][1])
		assert_equal [ { kind: :subtitle, value: "Sub", cols: 3 } ], rows[1]
	end

	test "header_start supports symbol hashes and form image_box mode" do
		sym_rows  = UI.header_start(icon: UI.symbol_hash(:calendar), title: "Events")
		form_rows = UI.header_start(icon: "avatar.png", title: "Edit", form: true)

		assert_equal :calendar, sym_rows[0][0].dig(:symbol, :concept)
		assert_equal :image_box, form_rows[0][0][:kind]
		assert_equal :avatar, form_rows[0][0][:key]
	end

	test "hidden_input_definitions flattens nested hashes and arrays while skipping CSRF/button keys" do
		attrs = {
			authenticity_token: "secret",
			button: "save",
			cal: "1",
			person_attributes: { name: "Ada" },
			tags: %w[a b]
		}

		defs = UI.hidden_input_definitions(attrs)

		assert_includes defs, { kind: :hidden, key: "cal", value: "1" }
		assert_includes defs, { kind: :hidden, key: "person_attributes][name", value: "Ada" }
		assert_includes defs, { kind: :hidden, key: "tags][]", value: "a" }
		assert_includes defs, { kind: :hidden, key: "tags][]", value: "b" }
		refute(defs.any? { |f| %w[authenticity_token button].include?(f[:key]) })
	end

	test "UI::Item builders produce compact, well-formed component definition hashes" do
		assert_equal({ kind: :gap, size: 2 }, UI::Item.gap(2))
		assert_equal [ { kind: :gap, size: 1, cols: 3, class: "text-xs" } ], UI::Item.gap_row(cols: 3)
		assert_equal({ kind: :label, value: "Name" }, UI::Item.label("Name"))
		assert_equal({ kind: :side_cell, value: "Team", align: :left, cols: 2 }, UI::Item.side_cell("Team", cols: 2))
		assert_equal({ kind: :top_cell, value: "Q1", align: :center }, UI::Item.top_cell("Q1"))
		assert_equal({ kind: :button, button: { kind: :add }, cols: 2 }, UI::Item.button({ kind: :add }, cols: 2))
		assert_equal({ kind: :dropdown, button: { kind: :add } }, UI::Item.dropdown({ kind: :add }))
		assert_equal({ kind: :table, rows: [] }, UI::Item.table(rows: []))
	end

	test "UI::Item builds form-input cells with extra options pass-through" do
		assert_equal(
			{ kind: :radio_button, key: :home, value: true, checked: false, align: :right,
				data: { action: "x" } },
			UI::Item.radio_button(key: :home, value: true, align: :right, data: { action: "x" })
		)
		assert_equal(
			{ kind: :select_collection, key: :location_id, options: %w[a b], value: 1, cols: 6 },
			UI::Item.select_collection(key: :location_id, options: %w[a b], value: 1, cols: 6)
		)
		assert_equal(
			{ kind: :text_box, key: :name, value: "Rival", placeholder: "Opponent", size: 12,
				options: %w[a b], data: { action: "y" } },
			UI::Item.text_box(key: :name, value: "Rival", placeholder: "Opponent", size: 12,
												options: %w[a b], data: { action: "y" })
		)
	end

	test "UI::Item.gap accepts css to match gap_row's convention" do
		assert_equal({ kind: :gap, size: 1, class: "border" },
								UI::Item.gap(1, class: "border"))
		assert_equal({ kind: :gap, size: 1, cols: 3 },
								UI::Item.gap(1, cols: 3),       # class nil → no :class key
								"class nil must not add :class to the hash")
	end

	test "UI::Item.radio_button defaults checked to false" do
		h = UI::Item.radio_button(key: :home, value: true)
		assert_equal false, h[:checked]
	end
end
