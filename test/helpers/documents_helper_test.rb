require "test_helper"

class DocumentsHelperTest < ActionView::TestCase
	include ApplicationHelper
	include RoutingHelper

	setup do
		@owner  = clubs(:mudclub)
		@club   = @owner
		@rdx    = nil
		@policy = Class.new do
			def new?      = true
			def destroy?  = true
			def versions? = true
			def activate? = true
			def archive?  = true
		end.new
		valid_kind = Document.kind_list(@owner).first.last
		@document  = Document.new(
			club: @owner,
			title: "Club Bylaws",
			kind: valid_kind,
			status: :draft,
			summary: "Annual general assembly rules",
			remarks: "Pending board review"
		)
		@document.file.attach(
			io: StringIO.new("%PDF-1.4\n"),
			filename: "bylaws.pdf",
			content_type: "application/pdf"
		)
		@document.save!
	end

	# ── document_header & document_table ──────────────────────

	test "document_header builds header with owner short name and subtitle" do
		hdr  = document_header(subtitle: Document.label(:plural))
		flat = hdr.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :title && f[:value] == @owner.s_name }
		assert flat.any? { |f| f[:kind] == :subtitle && f[:value] == Document.label(:plural) }
	end

	test "document_table renders document rows, add/delete buttons, and transition actions" do
		tbl = document_table(documents: [ @document ])

		assert tbl[:title].any? { |c| c[:kind] == :button }
		assert_equal 1, tbl[:rows].size

		row_items = tbl[:rows].first[:items]
		assert row_items.any? { |c| c[:value] == "Club Bylaws" }
		assert row_items.any? { |c| c[:kind] == :symbol }
		assert row_items.any? { |c| c[:kind] == :button && c.dig(:button, :kind) == :delete }
	end

	# ── document_show ─────────────────────────────────────────

	test "document_show renders summary, remarks, and image or pdf viewer when file is attached" do
		rows = document_show
		flat = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :text && f[:value] == "Annual general assembly rules" }
		assert flat.any? { |f| f[:kind] == :text && f[:value] == "Pending board review" }
		assert flat.any? { |f| f[:kind] == :pdf }

		@document.define_singleton_method(:file_type) { :image }
		img_flat = document_show.flatten.grep(Hash)
		assert img_flat.any? { |f| f[:kind] == :image }
	end

	# ── document_form_fields ──────────────────────────────────

	test "document_form_fields includes hidden active status only for new records" do
		persisted_flat = document_form_fields("Edit Document").flatten.grep(Hash)
		refute persisted_flat.any? { |f| f[:kind] == :hidden && f[:key] == :status }
		assert persisted_flat.any? { |f| f[:kind] == :text_box && f[:key] == :title }
		assert persisted_flat.any? { |f| f[:kind] == :select_box && f[:key] == :kind }

		@document = Document.new(club: @owner, kind: :payment_terms)
		new_flat  = document_form_fields("New Document").flatten.grep(Hash)
		assert new_flat.any? { |f| f[:kind] == :hidden && f[:key] == :status && f[:value] == :active }
	end

	# ── versions table ────────────────────────────────────────

	test "document_versions_header and document_versions_table list sibling versions with latest star" do
		hdr = document_versions_header
		assert hdr.flatten.grep(Hash).any? { |f| f[:kind] == :title && f[:value] == @document.title }

		tbl = document_versions_table
		assert tbl.size >= 2
		assert tbl.last.any? { |c| c[:kind] == :string && c[:value] == "★" }
	end
end
