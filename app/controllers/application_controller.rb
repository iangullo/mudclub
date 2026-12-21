# MudClub - The open source Rails platform to manage amateur sports clubs.
# Copyright (C) 2026  Iván González Angullo
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the Affero GNU General Public License as published
# by the Free Software Foundation, either version 3 of the License, or any
# later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.
#
# contact email - iangullo@gmail.com.

# app/controllers/participation/application_controller.rb
# ================================================
# Core shared controller methods
# ================================================
class ApplicationController < ActionController::Base
	# Prevent POST/PUT/DELETE probes to unknown paths from raising CSRF exceptions
	skip_forgery_protection only: :render_not_found
	include RoutingHelper

	DROWS_BY_DEVICE = { "desktop": 18, "tablet": 18, "mobile": 15 }.freeze

	# Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
	allow_browser versions: :modern
	before_action :set_application_context
	around_action :switch_locale

	# simplify calls to routing definitions
	helper RoutingHelper

	# Make these methods available to views and helpers
	helper_method :u_admin?, :u_club, :u_manager?, :u_person,
								:user_in_club?,	:date_string

	# auxliary check for params that need matching values
	def assert_param_matches!(param_name, value)
		param = params[param_name]
		return if param.blank?
		return if value&.id&.to_s == param.to_s

		raise ActiveRecord::RecordNotFound
	end

	# NEW authorization policy management approach.
	def check_policy!(policy_class, record: nil, **context)
		context[:club]  ||= @club
		context[:token] ||= @token
		policy = policy_class.new(current_user, record:, **context)
		method = "#{action_name}?"

		unless policy.respond_to?(method)
			raise NotImplementedError, "#{policy_class}##{method} not implemented"
		end

		deny_access unless policy.public_send(method)
		policy
	end

	# return a ButtonComponent object from a definition hash
	def create_button(button)
		button ? ButtonComponent.new(**button) : nil
	end

	# return FieldsComponent object from a fields array
	def create_fields(fields)
		fields ? FieldsComponent.new(fields) : nil
	end
	# return TableComponent object from a table hash
	def create_table(table, align: nil)
		table ? TableComponent.new(table, align:) : nil
	end

	# prepare typical controller index page variables
	def create_index(title:, fields: nil, table: nil, page: nil, retlnk: nil, submit: nil)
		@title  = create_fields(title)
		@fields = create_fields(fields)
		@table  = create_table(table)
		@page   = page
		if retlnk || submit
			@submit = create_submit(close: :back, retlnk:, submit:)
		else
			@submit = create_submit(close: :close, submit: nil)
		end
	end

	# Create a submit component
	def create_submit(close: :close, submit: :save, actions: [], retlnk: nil, frame: nil)
		SubmitComponent.new(close:, submit:, actions:, retlnk:, frame:)
	end

	# Where the user came from, for a "Back" link.
	# Only trusts same-origin referers; falls back to `default` otherwise.
	def back_link(default: root_path)
		case @rdx&.to_i
		when 0, nil	# return to default, typically provided by controller
			default
		when 1	# return to users home_path
			path_for(current_user)
		when 2	# return to log_path
			@club ? log_club_path(@club, **opts) : log_server_path(**opts)
		when 3
			return path_for(Membership.find(params[:member_id])) unless params[:member_id].blank?
			return path_for(User.find(params[:user_id])) unless params[:user_id].blank?
			default
		else
			default
		end
	end

	# ensure @season matches the calling context.
	# :obj is an object that has a :season_id link
	def get_season(obj: nil)
		unless @season&.id != obj&.season_id&.to_i
			@season = Season.search(obj&.season_id)
		end
		@season
	end

	# check if a string is an integer
	def is_integer(cad)
		cad.to_i.to_s == cad
	end

	# parse a value to determine if its true
	def to_boolean(value)
		ActiveModel::Type::Boolean.new.cast(value) || false
	end

	# standard message for actions that had no data to change
	def no_data_notice(trail: nil)
		cad = UI::Status.msg(:no_data)
		cad = "#{cad} (#{trail})" if trail
		helpers.flash_message(cad, "info")
	end

	# wrappers to manage navigation routing specifiers
	# rdx (radix) arguemnt specifies base url for this view
	#		nil=>toplevel
	#		0: club/season view)
	#		1: user home view
	#		2: server logs view
	def p_rdx
		get_param(:rdx)
	end

	def p_log
		get_param(:log)
	end

	def p_clubid
		get_param(:club_id, objid: true)
	end

	def p_seasonid
		get_param(:season_id, objid: true)
	end

	def p_teamid
		get_param(:team_id, objid: true)
	end

	def p_userid
		get_param(:user_id, objid: true)
	end

	# check if some specific params are passed
	def param_passed(*keys)
		current_hash = params
		keys.each do |key|
			return nil unless current_hash[key].present?
			current_hash = current_hash[key]
		end
		current_hash
	end

	# shared for PersonBearing related controllers
	def person_permitted_params(exclude_relationships: false)
		fields = [
			:id, :avatar, :name, :nick, :surname,
			:dni, :id_back, :id_front, :female,
			:birthday, :address, :email, :phone, :user_id
		]
		unless exclude_relationships
			fields << {
				relationships_attributes: [
					:id, :kind, :_destroy,
					{ related_person_attributes: [ :id, :dni, :name, :surname, :email, :phone ] }
				]
			}
		end
		fields
	end

	# register a new user action
	def register_action(kind, description, club: @club, url: nil, modal: nil)
		u_act = UserAction.new(
			user_id: current_user.id,
			club_id: club&.id,
			kind:, description:, url:, modal:
		)
		current_user.user_actions << u_act
		u_act.save
	end

	def render_not_found
		respond_to do |format|
			format.html { render file: Rails.public_path.join("404.html"), layout: false, status: :not_found }
			format.json { render json: { error: "Not Found" }, status: :not_found }
			format.any  { head :not_found }
		end
	end

	def requester_token
		return @requester_token if defined?(@requester_token)
		@requester_token =
			params[:token].presence ||
			request.headers["X-Requester-Token"].presence
	end

	def requester_token?
		requester_token.present?
	end

	def require_module(name)
		return if Server.module_enabled?(name)
		deny_access(Server.msg(:module_disabled))
	end

	# set the action's context
	def set_application_context
		Server.current
		@token = requester_token
		resolve_club_context

		if user_signed_in?
			@rdx    = p_rdx
			@season = Season.search(p_seasonid)
		else
			@season = Season.latest
		end

		@favicon = user_favicon(@club)
		@topbar  = TopbarComponent.new(
			user: current_user,
			club: @club,
			clubs: user_clubs, # reuses the memoized array from resolve_club_context
			home: u_path,
			logout: user_signed_in? ? destroy_user_session_path : nil,
			registrations_url: requester_registrations_path
		)
	end

	def load_participation_context(model_class = controller_name.classify.safe_constantize)
		# 0. Attempt to retrieve relevant ids
		member_id = get_param(:member_id) || get_param(:membership_id)
		team_id   = get_param(:team_id)

		# 1. Resolve parent records from nested route params if not already set by set_member / set_assignment
		@member ||= Membership.find(member_id) if member_id.present?
		@club   ||= @member&.club
		@team   ||= @club.teams.find(team_id) if @club && team_id.present?

		# 2. Verify URL hierarchy consistency whenever both parent & child IDs are present
		assert_param_matches!(:club_id, @club)     if @member
		assert_param_matches!(:member_id, @member) if @assignment

		# 3. Normalize @kind from record, query param, or nested form payload
		if @kind.blank? && model_class&.respond_to?(:kind_catalog)
			raw_kind = get_param(:kind)&.singularize&.to_sym
			@kind    = model_class.kind_catalog.normalize(raw_kind)
		end

		# 4. Load persistent index filter state
		s_kind  = @kind || "participation"
		@status ||= params[:status].presence || session.dig("#{s_kind}_filters", "status")
		@search ||= params[:search].presence || session.dig("#{s_kind}_filters", "search")
	end

	# switch app locale
	def switch_locale(&action)
		@locale = resolve_locale
		I18n.with_locale(@locale, &action)
	end

	# Standard string format for date values
	def date_string(date)
		case date
		when Date, Time, DateTime
			date&.strftime("%d/%m/%Y")
		else
			""
		end
	end

	def u_admin?
		@u_admin ||= current_user&.admin?
	end

	def u_manager?
		@u_manager ||= current_user&.is_manager?(@club)
	end

	def u_club
		defined?(@club) ? @club : resolve_club_context
	end

	def u_person
		@u_person ||= current_user&.person
	end

	# wrapper to manage return links home path
	def u_path
		user_signed_in? ? user_path(current_user, rdx: 1) : "/"
	end

	# Check whether the user's club is the same as @club
	def user_in_club?(club = @club)
		return false unless current_user && club.is_a?(Club)
		current_user.member_of?(club)
	end

	# check if a string is a valid date
	def valid_date(v_string)
		return nil if (d_str = v_string&.last(10))&.length != 10
		d_hash = Date._parse(d_str)
		return nil if d_hash&.size !=3
		v_date = Date.valid_date?(d_hash[:year].to_i, d_hash[:month].to_i, d_hash[:day].to_i)
		v_date ? d_str : nil
	end

	private
		class AccessDenied < StandardError; end

		rescue_from AccessDenied do |e|
			respond_to do |format|
				notice = helpers.flash_message(e.message, :error)
				format.html         { redirect_to root_path, notice:, status: :see_other }
				format.turbo_stream { redirect_to root_path, notice:, status: :see_other }
				format.json         { render json: { error: e.message }, status: :forbidden }
			end
		end

		def add_obj_error(obj, message)
			obj.errors.add(:base, message)
			false
		end

		def deny_access(message = UI::Message.msg(:access_denied))
			raise AccessDenied, message
		end

		# get a param either from base or from a sub-node
		def get_param(base = resource_param_key, key, objid: false)
			res = param_passed(key) || param_passed(base, key)

			objid && res ? res.to_i : res
		end

		# shared abstraction to handle object merge modal requests
		# must be passed the response format, record, merge candidates
		# and record_params
		def handle_object_merge(format, record, candidates, attrs, current_person: :default, form_url: nil, form_method: nil)
			status  = :unprocessable_entity
			partial = { partial: "shared/merge", locals: { record:, form_url:, form_method: }.compact }
			prepare_person_bearing_merge(record, candidates, attrs, current_person:)

			format.turbo_stream do
				render turbo_stream: turbo_stream.replace("modal", **partial), status:
			end
			format.html { render(**partial, status:) }
			format.json { render json: { status: :offer_merge }, status: :multiple_choices }
		end

		# Calculate pagination parameters based on available screen space or other criteria
		def paginate(data, lines = 1)
			drows    = DROWS_BY_DEVICE.fetch(helpers.device, 25)
			per_page = (drows/lines).round
			data.page(params[:page] || 1).per(per_page)
		end

		def perform_status_change(obj, target)
			return add_obj_error(obj, "Status not supported") unless obj.respond_to?(:status=)

			method = obj.respond_to?(:transition_method_for) ? obj.transition_method_for(target) : nil

			begin
				success =
					if method && obj.respond_to?(method)
						obj.public_send(method)
					else
						obj.update!(status: target)
					end

				return true if success

				obj.errors.add(:base, obj.msg(:status_fail))
				false
			rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotSaved, ArgumentError => e
				obj.errors.add(:base, e.message) if obj.errors.empty?
				false
			rescue StandardError, NotImplementedError => e
				Rails.logger.error("[status] #{obj.class}##{method || :update!}: #{e.class}: #{e.message}")
				obj.errors.add(:base, obj.msg(:status_fail)) if obj.errors.empty?
				false
			end
		end

		def prepare_person_bearing_merge(obj, candidates, attrs, current_person: :default)
			@header       = create_fields(helpers.person_show_header(obj, id_pic: false))
			@merge_fields = create_fields(helpers.person_merge_fields(obj, candidates, attrs, current_person:))
			@submit       = create_submit
		end

		# Re-resolve `obj` (or its parent Membership) if `Person#absorb!` consolidated
		# and deleted its underlying row during a duplicate merge.
		def rebind_person_obj(obj)
			return obj unless obj.persisted?

			case obj
			when Membership
				unless Membership.exists?(obj.id)
					return obj.person.memberships.find_by!(club_id: obj.club_id, kind: obj.kind)
				end
			when Assignment
				unless Assignment.exists?(obj.id)
					surviving_member = obj.person.memberships.find_by!(club_id: obj.club.id, kind: obj.membership.kind)
					return surviving_member.assignments.find_by!(team_id: obj.team_id, kind: obj.kind)
				end
				if obj.membership&.persisted? && !Membership.exists?(obj.membership.id)
					obj.membership = obj.person.memberships.find_by!(club_id: obj.club.id, kind: obj.membership.kind)
				end
			end

			obj
		end

		# merge person duplicates
		def rebuild_or_merge_person(obj, attrs)
			return rebuild_person_bearing(obj, attrs) if attrs[:person_merge].blank?

			case attrs[:person_merge]
			when "__new__", "__keep__"
				obj.person ||= Person.new
			else
				canonical = Person.find(attrs[:person_merge])
				if canonical
					canonical.absorb!(obj.person) if obj.person&.persisted? && obj.person != canonical
					obj.person = canonical
				end
			end

			obj = rebind_person_obj(obj)
			obj.person.rebuild(attrs[:person_attributes])
			obj.rebuild(attrs.except(:person_attributes))
			{ status: :ok, person: obj.person, record: obj }
		end

		def rebuild_person_bearing(obj, attrs)
			resolution = obj.rebuild(attrs)
			case resolution.status
			when :ok
				{ status: :ok, person: obj.person }

			when :ambiguous
				{ status: :offer_merge, candidates: resolution.candidates, reason: :ambiguous }

			when :probable
				{ status: :offer_merge, candidates: resolution.candidates, reason: :probable }

			when :conflict
				{ status: :offer_merge, candidates: resolution.conflicts.values.uniq, reason: :conflict }

			else
				{ status: :invalid, message: "Cannot process submitted data: #{attrs}" }
			end
		end

		# re-usable error hanadling for all controllers
		def render_form_errors(action, format, record:, result: nil, fallback_message: nil)
			template = (action == :create ? :new : action)
			prepare_form(template) if respond_to?(:prepare_form, true)

			message = result&.dig(:message).presence ||
								record&.errors&.full_messages&.to_sentence.presence ||
								fallback_message
			notice  = helpers.flash_message(message, "error")

			format.html         { render template, notice:, status: :unprocessable_entity }
			format.turbo_stream { render template, formats: :html, notice:, status: :unprocessable_entity }
			format.json         { render json: record.errors, status: :unprocessable_entity }
		end

		def requester_registrations_path
			return nil unless current_user || session_registration_tokens.any?
			has_mine = current_user&.person_id && Registration.submitted_by(current_user.person_id).any?
			my_registrations_path if has_mine || session_registration_tokens.any?
		end

		# determine which club should be used as @club
		def resolve_club_context
			return @club if defined?(@club)

			# 1. ServerController is always global context
			if controller_name == "server"
				session.delete(:current_club_id)
				return @club = nil
			end

			# 2. Explicit ?club_id=none (only clears session for admins or multi-club users)
			if params[:club_id].to_s == "none"
				if current_user&.admin? || user_clubs.size != 1
					session.delete(:current_club_id)
					return @club = nil
				end
			end

			# 3. Explicit club from URL (/clubs/:club_id/... or /clubs/:id on ClubsController)
			explicit_id = params[:club_id].presence || (controller_name == "clubs" ? params[:id].presence : nil)
			if explicit_id.present?
				# Check in-memory user_clubs first to avoid an extra Club.find_by query
				@club = user_clubs.find { |c| c.id == explicit_id.to_i } || Club.find_by(id: explicit_id)
				if @club && (current_user&.admin? || user_clubs.any? { |c| c.id == @club.id })
					session[:current_club_id] = @club.id
				end
				return @club
			end

			return @club = nil unless user_signed_in?

			# 4. Restore last active club from session (in-memory check for regular users)
			if session[:current_club_id].present?
				target_id = session[:current_club_id].to_i
				@club =
					if current_user.admin?
						user_clubs.find { |c| c.id == target_id } || Club.find_by(id: target_id)
					else
						user_clubs.find { |c| c.id == target_id }
					end
				return @club if @club
				session.delete(:current_club_id)
			end

			# 5. Default fallback:
			# - Single-club users ALWAYS stay anchored to their one club (even admins if they have 1 club, or non-admins)
			# - Multi-club non-admins default to their first club
			# - System admins with 0 or 2+ clubs default to global server context (nil)
			if user_clubs.size == 1 || (user_clubs.any? && !current_user.admin?)
				@club = user_clubs.first
				session[:current_club_id] = @club.id
			else
				@club = nil
			end

			@club
		end

		# resolve locale to apply
		def resolve_locale
			requested = params[:locale] || current_user&.locale || session[:locale] || Server.default_locale
			available = I18n.available_locales.map(&:to_s)
			available.include?(requested.to_s) ? requested.to_sym : I18n.default_locale
		end

		# return singular resource key to fecth params/etc
		def resource_param_key
			controller_name.singularize
		end

		def session_registration_tokens
			session[:registration_tokens] || {}
		end

		def status_only_update?(obj)
			status_value_for(obj).present? &&
				get_param(:person_attributes).blank? &&
				get_param(:person_merge).blank?
		end

		def status_value_for(obj)
			get_param(obj.model_name.param_key, :status)
		end

		def user_clubs
			return [] unless user_signed_in?
			@user_clubs ||= current_user.clubs.distinct.to_a
		end


		# determine the app favicon based on active club avatar or server logo
		def user_favicon(club = @club)
			return club.avatar if club&.avatar&.attached?

			srv = Server.server_logo
			return srv if srv.respond_to?(:attached?) ? srv.attached? : srv.present?

			"mudclub.svg"
		end
end
