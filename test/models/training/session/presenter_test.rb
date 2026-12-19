require "test_helper"

class Training::Session::PresenterTest < ActiveSupport::TestCase
	test "show_cols is 3" do
		assert_equal 3, session.presenter.show_cols
	end

	test "form_fields is empty (session form is header-only)" do
		assert_equal [], session.presenter.form_fields(policy: nil)
	end

	test "show_fields returns a single accordion row" do
		e     = persisted_session
		frags = e.presenter.show_fields(policy: nil)

		assert_equal 1, frags.size
		assert_equal :accordion, frags.first.first[:kind]
	end

	test "show_targets renders defense and offense rows" do
		e     = persisted_session
		rows  = e.presenter.show_targets(policy: nil)
		lines = rows.flatten.select { |f| f.is_a?(Hash) && f[:kind] == :lines }

		assert_equal 2, lines.size, "expected one :lines cell for defense and one for offense"
	end

	test "header_fragments renders coach export controls when export? is allowed" do
		e      = persisted_session
		policy = policy_double(export: true, copy: true, attendance: true)
		res    = [ [ nil, {} ] ]

		frags = e.presenter.header_fragments(res:, policy:, user: nil, cal: "1")
		flat  = frags.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :button && f.dig(:button, :symbol, :concept) == :pdf }
		assert flat.any? { |f| f[:kind] == :button && f.dig(:button, :kind) == :action }
		assert flat.any? { |f| f[:kind] == :dropdown && f.dig(:button, :symbol) == :pie }
		assert flat.any? { |f| f[:kind] == :button && f.dig(:button, :symbol) == :attendance }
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
		e.presenter.pdf(pdf)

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

		def policy_double(export: false, copy: false, attendance: false)
			Class.new do
				define_method(:export?)     { export }
				define_method(:copy?)       { copy }
				define_method(:attendance?) { attendance }
				define_method(:show_task?)  { true }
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
