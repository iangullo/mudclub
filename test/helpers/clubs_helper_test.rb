require "test_helper"

class ClubsHelperTest < ActionView::TestCase
	include ApplicationHelper
	include RoutingHelper

	setup do
		Server.reload!
		@club        = clubs(:mudclub)
		@season      = seasons(:current)
		@current_usr = users(:admin_user)
		@ctrl_name   = "clubs"
		@act_name    = "show"
		@policy      = policy_double
	end

	teardown do
		Server.reload!
	end

	# ── club_header ───────────────────────────────────────────

	test "club_header renders name and contact info for signed-in user" do
		rows = club_header
		flat = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :string && f[:value] == @club.name }
		assert flat.any? { |f| f[:kind] == :contact && f[:email] == @club.email }
	end

	test "club_header renders season teams subtitle when signed out or on teams#index" do
		@current_usr = nil
		anon_rows    = club_header
		assert anon_rows.flatten.grep(Hash).any? { |f| f[:kind] == :label && f[:value].include?(@season.name) }

		@current_usr = users(:admin_user)
		@ctrl_name   = "teams"
		@act_name    = "index"
		idx_rows     = club_header
		assert idx_rows.flatten.grep(Hash).any? { |f| f[:kind] == :label && f[:value].include?(@season.name) }
	end

	test "club_header renders editable nick and name inputs when form: true" do
		rows = club_header(form: true)
		flat = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :text_box && f[:key] == :nick }
		assert flat.any? { |f| f[:kind] == :text_box && f[:key] == :name }
	end

	# ── club_table ────────────────────────────────────────────

	test "club_table renders club rows and policy-gated add/delete buttons" do
		tbl = club_table(clubs: [ @club ])

		assert tbl[:title].any? { |c| c[:kind] == :button }
		assert_equal 1, tbl[:rows].size
		assert_equal @club.nick, tbl[:rows].first[:items][1][:value]
		assert tbl[:rows].first[:items].any? { |c| c[:kind] == :button }

		@policy = policy_double(new: false, destroy: false)
		restricted = club_table(clubs: [ @club ])
		refute restricted[:title].any? { |c| c[:kind] == :button }
		refute restricted[:rows].first[:items].any? { |c| c[:kind] == :button }
	end

	# ── club_links ────────────────────────────────────────────

	test "club_links renders full jump buttons for managers and compact row for public visitors" do
		rows = club_links
		flat = rows.flatten.grep(Hash)

		assert flat.any? { |b| b.dig(:button, :symbol) == :board_member }
		assert flat.any? { |b| b.dig(:button, :symbol) == :athlete }
		assert flat.any? { |b| b.dig(:button, :symbol) == :actions }

		@policy = policy_double(show_details: false, accepts_registrations: false)
		pub_rows = club_links
		assert_equal 1, pub_rows.size
		assert_equal 2, pub_rows.first.size # Teams + Locations only
	end

	# ── club_edit_accordion ───────────────────────────────────

	test "club_edit_accordion builds 4 configuration sections and reflects server gates" do
		Server.instance.update_settings!(
			enabled_modules: [ "admissions" ],
			public_clubs_enabled: false,
			public_directory_enabled: false
		)

		form_builder = nil
		form_with(model: @club, url: club_path(@club)) { |f| form_builder = f }

		acc = club_edit_accordion(form: form_builder)
		assert_equal 4, acc[:objects].size

		mod_html = render(acc[:objects][3][:content])
		assert_includes mod_html, "admissions"
	end

	private
		def action_name     = @act_name
		def controller_name = @ctrl_name
		def current_user    = @current_usr
		def device          = "desktop"

		def policy_double(
			new: true, destroy: true, show_details: true, view_coaches: true,
			view_athletes: true, index: true, view_documents: true,
			accepts_registrations: false, manage_members: true, log: true
		)
			Class.new do
				define_method(:new?)                   { new }
				define_method(:destroy?)               { destroy }
				define_method(:show_details?)          { show_details }
				define_method(:view_coaches?)          { view_coaches }
				define_method(:view_athletes?)         { view_athletes }
				define_method(:index?)                 { index }
				define_method(:view_documents?)        { view_documents }
				define_method(:accepts_registrations?) { accepts_registrations }
				define_method(:manage_members?)        { manage_members }
				define_method(:log?)                   { log }
			end.new
		end
end
