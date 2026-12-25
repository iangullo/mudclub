require "test_helper"

class ButtonComponentTest < ActiveSupport::TestCase
	include ViewComponent::TestHelpers

	# ─── validation ─────────────────────────────────
	test "raises when :kind is missing" do
		assert_raises(ArgumentError) { ButtonComponent.new(label: "X") }
	end

	test "raises when :url is missing for a URL-kind" do
		assert_raises(ArgumentError) { ButtonComponent.new(kind: :link) }
	end

	# ─── rendering ──────────────────────────────────
	test "renders a link when :url is given" do
		html = render_inline(ButtonComponent.new(kind: :link, label: "Click", url: "/path")).to_html
		assert_includes html, 'href="/path"'
	end

	test "renders a <button> when :url is not given" do
		html = render_inline(ButtonComponent.new(kind: :action, label: "Go")).to_html
		assert_includes html, "<button"
	end

	test "renders a submit button for :save" do
		html = render_inline(ButtonComponent.new(kind: :save)).to_html
		assert_includes html, 'type="submit"'
	end

	test "renders nothing when initialized with empty hash" do
		assert_raises(ArgumentError) { ButtonComponent.new({}) }
	end

	# ─── class generation ───────────────────────────
	test "applies red hover classes for :delete" do
		html = render_inline(ButtonComponent.new(kind: :delete, url: "/x", name: "item")).to_html
		assert_includes html, "hover:bg-red-200"
		assert_includes html, "text-red-700"
	end

	test "applies yellow classes for :edit" do
		html = render_inline(ButtonComponent.new(kind: :edit, url: "/x")).to_html
		assert_includes html, "hover:bg-yellow-200"
		assert_includes html, "text-yellow-700"
	end

	test "applies green classes for :save" do
		html = render_inline(ButtonComponent.new(kind: :save)).to_html
		assert_includes html, "hover:bg-green-200"
		assert_includes html, "text-green-700"
	end

	test "applies blue-hover classes for :jump" do
		html = render_inline(ButtonComponent.new(kind: :jump, url: "/x", label: "Go")).to_html
		assert_includes html, "hover:bg-blue-100"
	end

	test "applies gray classes for :back" do
		html = render_inline(ButtonComponent.new(kind: :back, url: "/x")).to_html
		assert_includes html, "hover:bg-gray-200"
		assert_includes html, "text-gray-700"
	end

	test "applies filled blue classes for :login" do
		html = render_inline(ButtonComponent.new(kind: :login)).to_html
		assert_includes html, "bg-blue-900"
		assert_includes html, "text-gray-200"
		assert_includes html, "hover:bg-blue-700"
		assert_includes html, "focus:bg-blue-700"
	end

	test "applies filled gray classes for :action" do
		html = render_inline(ButtonComponent.new(kind: :action)).to_html
		assert_includes html, "bg-gray-100"
		assert_includes html, "text-gray-700"
		assert_includes html, "hover:bg-gray-300"
	end

	# ─── URL generation per kind ────────────────────
	test ":call builds a tel: URL from :value" do
		html = render_inline(ButtonComponent.new(kind: :call, value: "666777888")).to_html
		assert_includes html, 'href="tel:666777888"'
	end

	test ":email builds a mailto: URL from :value" do
		html = render_inline(ButtonComponent.new(kind: :email, value: "a@b.c")).to_html
		assert_includes html, 'href="mailto:a@b.c"'
	end

	test ":whatsapp uses the app URL by default" do
		html = render_inline(ButtonComponent.new(kind: :whatsapp, value: "666 77 88 88")).to_html
		assert_includes html, "whatsapp://send?phone=666778888"
	end

	test ":whatsapp uses the web URL when web: true" do
		html = render_inline(ButtonComponent.new(kind: :whatsapp, value: "666 77 88 88", web: true)).to_html
		assert_includes html, "https://web.whatsapp.com/send?phone=666778888"
	end

	# ─── data attributes ────────────────────────────
	test "turbo_frame defaults to _top" do
		html = render_inline(ButtonComponent.new(kind: :action)).to_html
		assert_includes html, 'turbo-frame="_top"'
	end

	test "turbo_frame can be overridden" do
		html = render_inline(ButtonComponent.new(kind: :action, frame: :modal)).to_html
		assert_includes html, 'turbo-frame="modal"'
	end

	test ":delete sets turbo_method to delete" do
		html = render_inline(ButtonComponent.new(kind: :delete, url: "/x", name: "item")).to_html
		assert_includes html, 'turbo-method="delete"'
	end

	test "submit kinds set processing controller" do
		html = render_inline(ButtonComponent.new(kind: :save)).to_html
		assert_includes html, 'controller="processing"'
	end

	# ─── labels ─────────────────────────────────────
	test "fills label from I18n for known kinds" do
		# Using with_stub to keep testing fully independent from external locale YAML files
		with_stub(I18n, :t, "Mocked Back Action") do
			html = render_inline(ButtonComponent.new(kind: :back, url: "/x")).to_html
			assert_includes html, "Mocked Back Action"
		end
	end

	test "custom label is preserved" do
		html = render_inline(ButtonComponent.new(kind: :back, url: "/x", label: "Go back")).to_html
		assert_includes html, "Go back"
	end

	# ─── custom class overrides ─────────────────────
	test "accepts a custom b_class and preserves it" do
		html = render_inline(ButtonComponent.new(kind: :action, b_class: "custom-x")).to_html
		assert_includes html, "custom-x"
		assert_includes html, "action-btn"
	end

	test "accepts a custom d_class and skips kind styling" do
		html = render_inline(ButtonComponent.new(kind: :delete, url: "/x", name: "x", d_class: "override")).to_html
		assert_includes html, "override"
		refute_includes html, "hover:bg-red-200"
	end

	# ─── symbol handling ────────────────────────────
	test "bare symbol is converted to a symbol hash" do
		html = render_inline(ButtonComponent.new(kind: :action, symbol: :person)).to_html
		assert_includes html, "person"
	end

	test ":link with a bare symbol normalizes it and renders without errors" do
			html = render_inline(
					ButtonComponent.new(kind: :link, url: "/x", symbol: :calendar)
			).to_html

			refute_includes html, "A UI component failed to render"
			# symbol hash should have been built, so an <svg>/<i> is emitted (SymbolComponent)
			assert_match(/<svg|<i /, html)
	end

	test ":jump with a bare symbol still normalizes it and renders" do
			html = render_inline(
					ButtonComponent.new(kind: :jump, url: "/x", label: "Go", symbol: :home)
			).to_html

			refute_includes html, "A UI component failed to render"
	end

	test "icon + symbol combination does not crash render_image" do
			html = render_inline(
					ButtonComponent.new(kind: :action, icon: "x.svg", symbol: :person)
			).to_html

			refute_includes html, "A UI component failed to render"
	end

	# ─── confirmations, attributes & turbo method ───
	test "never emits legacy data-confirm alongside data-turbo-confirm" do
		confirm_kinds = {
			anonymize: { url: "/x", name: "item" },
			clear:     { url: "/x", name: "item" },
			delete:    { url: "/x", name: "item" },
			discard:   { url: "/x" },
			import:    {},
			save:      {}
		}

		confirm_kinds.each do |kind, extra_attrs|
			doc = parsed(render_inline(ButtonComponent.new(kind: kind, **extra_attrs)).to_html)
			action_el = doc.at_css("a, button")

			assert action_el["data-turbo-confirm"].present?, "Expected data-turbo-confirm for :#{kind}"
			assert_nil action_el["data-confirm"], "Expected no legacy data-confirm for :#{kind}"
		end
	end

	test ":discard sets turbo_method and" do
		html = render_inline(ButtonComponent.new(kind: :discard, url: "/x")).to_html
		assert_includes html, 'turbo-method="post"'
	end

	test "explicit method overrides kind default" do
		html = render_inline(
			ButtonComponent.new(kind: :delete, url: "/x", method: :patch)
		).to_html

		assert_includes html, 'turbo-method="patch"'
		refute_includes html, 'turbo-method="delete"'
	end

	test "method: nil disables the default turbo method" do
		html = render_inline(
			ButtonComponent.new(kind: :delete, url: "/x", method: nil)
		).to_html

		refute_includes html, "turbo-method="
	end

	test "passes arbitrary button attributes through" do
		html = render_inline(
			ButtonComponent.new(
				kind: :save,
				name: "continue_to",
				value: "/drafts/1/update"
			)
		).to_html

		assert_includes html, 'name="continue_to"'
		assert_includes html, 'value="/drafts/1/update"'
	end

	test "passes arbitrary data attributes through" do
		html = render_inline(
			ButtonComponent.new(
				kind: :save,
				data: { turbo_frame: :modal }
			)
		).to_html

		assert_includes html, 'turbo-frame="modal"'
	end

	test ":calendar_event applies calendar colour classes" do
		html = render_inline(
			ButtonComponent.new(
				kind: :calendar_event,
				url: "/x",
				color: :green
			)
		).to_html

		assert_includes html, "bg-green-300"
		assert_includes html, "hover:bg-green-700"
	end

	test "renders a string tooltip" do
		html = render_inline(
			ButtonComponent.new(
				kind: :calendar_event,
				url: "/x",
				color: :green,
				tooltip: "Training"
			)
		).to_html

		assert_includes html, "Training"
	end

	test "renders tooltip rows as a table" do
		html = render_inline(
			ButtonComponent.new(
				kind: :calendar_event,
				url: "/x",
				color: :green,
				tooltip: {
					rows: [
						[ "Home", 24 ],
						[ "Away", 18 ]
					]
				}
			)
		).to_html

		assert_includes html, "<table"
		assert_includes html, "Home"
		assert_includes html, "24"
		assert_includes html, "Away"
		assert_includes html, "18"
	end

	test "renders tooltip text and rows together" do
		html = render_inline(
			ButtonComponent.new(
				kind: :calendar_event,
				url: "/x",
				color: :green,
				tooltip: {
					text: "Match result",
					rows: [
						[ "Home", 24 ],
						[ "Away", 18 ]
					]
				}
			)
		).to_html

		assert_includes html, "Match result"
		assert_includes html, "<table"
	end

	test "calendar tooltip is layered above other content" do
		render_inline(
			ButtonComponent.new(
				kind: :calendar_event,
				color: :blue,
				label: "Training",
				url: "/events/1",
				tooltip: "Details"
			)
		)

		assert_selector ".z-40"
		assert_selector ".group-hover\\:opacity-100"
	end

	test "calendar tooltip tables default to left alignment" do
		render_inline(
			ButtonComponent.new(
				kind: :calendar_event,
				color: :blue,
				label: "Training",
				url: "/events/1",
				tooltip: {
					rows: [ [ "Duration", "60 min" ] ]
				}
			)
		)

		assert_selector "table.text-left"
		assert_selector "td.text-left"
	end
end
