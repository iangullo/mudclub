require "test_helper"

class UsersHelperTest < ActionView::TestCase
	include ApplicationHelper
	include ParticipationHelper
	include PeopleHelper
	include RoutingHelper

	setup do
		@club         = clubs(:mudclub)
		@user         = users(:admin_user)
		@current_usr  = @user
		@u_admin_flag = true
		@u_acts       = []
		@rdx          = nil
		@search       = nil
		@policy       = Class.new do
			def new?           = true
			def destroy?       = true
			def update?        = false
			def clear_actions? = true
		end.new
	end

	# ── user_show & user_roles ────────────────────────────────

	test "user_show includes password change button only when viewing own profile" do
		own_rows = user_show
		own_flat = own_rows.flatten.grep(Hash)
		assert own_flat.any? { |f| f[:kind] == :button && f.dig(:button, :symbol) == :key }

		@current_usr = User.new(person: people(:bob))
		other_rows   = user_show
		other_flat   = other_rows.flatten.grep(Hash)
		refute other_flat.any? { |f| f[:kind] == :button && f.dig(:button, :symbol) == :key }
	end

	test "user_show appends actions button when @u_acts is present" do
		@u_acts = [ Struct.new(:date_time, :description).new("2026/05/01 10:00", "Logged in") ]
		rows    = user_show
		flat    = rows.flatten.grep(Hash)

		assert flat.any? { |f| f[:kind] == :button && f.dig(:button, :url) == actions_user_path(@user) }
	end

	test "user_roles builds inline and bordered table role badges" do
		@user.update!(role: :admin)

		inline = user_roles(@user, table: false)
		assert_equal :roles, inline[:kind]
		assert_equal :left, inline[:align]
		assert inline[:symbols].any? { |s| s.dig(:symbol, :concept) == "website" }

		table_cell = user_roles(@user, table: true).first
		assert_equal "border", table_cell[:class]
	end

	# ── forms ─────────────────────────────────────────────────

	test "user_form_header, user_form_pass, and user_form_role build account form fields" do
		@rdx     = 1
		hdr_flat = user_form_header(title: "Edit User").flatten.grep(Hash)
		assert hdr_flat.any? { |f| f[:kind] == :text_box && f[:key] == :name }
		assert hdr_flat.any? { |f| f[:kind] == :email_box && f[:key] == :email }

		pass_flat = user_form_pass.flatten.grep(Hash)
		assert pass_flat.any? { |f| f[:kind] == :password_box && f[:key] == :password }
		assert pass_flat.any? { |f| f[:kind] == :password_box && f[:key] == :password_confirmation }

		role_flat = user_form_role.flatten.grep(Hash)
		assert role_flat.any? { |f| f[:kind] == :select_box && f[:key] == :role }
		assert role_flat.any? { |f| f[:kind] == :select_box && f[:key] == :locale }
		assert role_flat.any? { |f| f[:kind] == :hidden && f[:key] == :rdx && f[:value] == 1 }
	end

	# ── user_actions & user_table ─────────────────────────────

	test "user_actions_table and user_actions_clear format action logs and scope target name" do
		assert_nil user_actions_clear([])

		act = Struct.new(:date_time, :description).new("2026/05/01 12:00", "Updated team")
		tbl = user_actions_table([ act ])
		assert_equal 2, tbl.size
		assert_equal "Updated team", tbl.last.last[:value]

		@u_admin_flag = false
		clear_btn = user_actions_clear([ act ])
		assert_equal :clear, clear_btn[:kind]
		assert_includes clear_btn[:name], @club.nick
	end

	test "user_table builds user rows with active icon, roles, contact, and delete button" do
		tbl = user_table(users: [ @user ])

		assert tbl[:title].any? { |c| c[:kind] == :button }
		assert_equal 1, tbl[:rows].size
		assert_equal @user.s_name, tbl[:rows].first[:items][1][:value]
		assert tbl[:rows].first[:items].any? { |c| c[:kind] == :button }
	end

	private
		def current_user      = @current_usr
		def date_string(date) = date&.strftime("%Y/%m/%d").to_s
		def device            = "desktop"
		def u_admin?          = @u_admin_flag
end
