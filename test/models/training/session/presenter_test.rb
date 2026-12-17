require "test_helper"

class Training::Session::PresenterTest < ActiveSupport::TestCase
	test "show_cols is 3" do
		assert_equal 3, session.presenter.show_cols
	end

	test "form_fields is empty (session form is header-only)" do
		assert_equal [], session.presenter.form_fields(nil, policy: nil)
	end

	test "show_fields returns a single accordion row" do
		e     = persisted_session
		frags = e.presenter.show_fields(view_double, policy: nil)

		assert_equal 1, frags.size
		assert_equal :accordion, frags.first.first[:kind]
	end

	test "show_targets renders defense and offense rows" do
		e     = persisted_session
		rows  = e.presenter.show_targets(view_double, policy: nil)
		lines = rows.flatten.select { |f| f.is_a?(Hash) && f[:kind] == :lines }

		assert_equal 2, lines.size, "expected one :lines cell for defense and one for offense"
	end

	test "created_notice includes the session date" do
		I18n.with_locale(:en) do
			e = persisted_session(start_time: Time.zone.parse("2026-03-15 18:00"))
			assert_match(/2026\/03\/15/, e.presenter.created_notice)
		end
	end

	test "pdf calls the expected context methods" do
		e   = persisted_session
		pdf = PdfDouble.new
		e.presenter.pdf(nil, pdf)

		assert_includes pdf.calls, :pdf_label_text
		assert_includes pdf.calls, :pdf_separator_line
		assert_includes pdf.calls, :pdf_new_page
		assert_includes pdf.calls, :pdf_subtitle
	end

	test "workload returns a title and empty data for an empty session" do
		w = session.presenter.workload("kind")
		assert_kind_of String, w[:title]
		assert_equal({}, w[:data])
	end

	private
		def session(**attrs)           = build_session(**attrs).specific
		def persisted_session(**attrs) = session(**attrs).tap(&:save!)

		def view_double
			@view_double ||= Class.new do
				def topcell_item(value)        = { kind: :top_cell, value: }
				def gap_row(**opts)            = { kind: :gap, **opts }
				def path_for(*, **)            = "/stub"
				def label_item(value, **)      = { kind: :label, value: }
				def gap_item(size = 1)         = { kind: :gap, size: }
			end.new
		end

		class PdfDouble
			attr_reader :calls
			def initialize = @calls = []
			%i[pdf_label_text pdf_separator_line pdf_subtitle pdf_rich_text pdf_new_page].each do |m|
				define_method(m) { |*args, **kwargs| @calls << m }
			end
		end
end
