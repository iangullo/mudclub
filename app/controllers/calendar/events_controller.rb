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

# app/controllers/calendar/events_controller.rb
# ================================================
# Management of MudClub events (training sessions, matches, rest days)
# ================================================
class Calendar::EventsController < ApplicationController
	include Filterable
	include PdfGenerator

	before_action :set_event, only: %i[
		show edit add_task show_task edit_task
		athlete_stats edit_athlete_stats
		load_chart attendance copy update destroy
	]

	include Calendar::EventAttendance
	include Calendar::EventDuplication
	include Calendar::EventStats
	include Training::SessionTasks

	# GET /events or
	# GET /teams/1/events.ics or /clubs/1/events.ics - export to calendar apps
	def index
		get_event_context

		@policy = check_policy!(Calendar::EventPolicy, club: @club, team: @team)

		owner      = @team || @club || @user
		create_url = new_event_path if @policy.create?
		season     = @season || @team&.season
		start_date = (params[:start_date] ? params[:start_date] : Date.current.at_beginning_of_month).to_date
		url        = events_path(season:, start_date:)
		anchor     = { url:, rdx: @rdx }

		respond_to do |format|
			format.html do
				@title    = create_fields(helpers.event_index_header(team: @team, season:))
				@calendar = CalendarComponent.new(anchor:, create_url:, owner:, start_date:)
				zerolnk   = (@team ? club_team_path(@team.club, @team) : club_path(@club, season_id: season&.id))
				@submit   = create_submit(close: :back, submit: nil, retlnk: back_link(default: zerolnk))
			end

			format.ics do
				f_name   = "#{owner.to_s.parameterize}.ics"
				calendar = Calendar::ICalendar.new(owner.events.includes(:team, :location), name: owner.to_s, host: request.base_url)
				register_action(:exported, "#{Calendar::Event.msg(:exported, kind: owner.label)} '#{f_name}'")
				send_data calendar.to_ics, filename: f_name, type: "text/calendar; charset=utf-8"
			end
		end
	end

	# GET /events/1, /events/1.ics, or /events/1.pdf
	def show
		@policy = check_policy!(Calendar::EventPolicy, record: @event)

		respond_to do |format|
			format.html do
				set_athlete
				title  = helpers.event_header(cols: @event.kind_session? ? 3 : nil)
				submit = path_for(@event.generic, action: :edit, cal: @cal) if @policy.edit?
				person = @athlete&.person || u_person

				if @event.kind_holiday?
					@header = create_fields(title)
					@submit = create_submit(submit:, frame: :modal)
				elsif @event.kind_session? && @event.team.has_athlete?(person)
					athlete_id = (
						@athlete ||
						@event.team.athletes(on: @event.start_time.to_date).joins(:membership)
									.find_by(memberships: { person_id: person.id })
					)&.id
					redirect_to path_for(@event.generic, action: :athlete_stats, athlete_id:, cal: @cal), data: { turbo_action: "replace" }
				else
					@title  = create_fields(title)
					@fields = create_fields(@event.presenter.show_fields(policy: @policy, team: @team, cal: @cal))
					if (t = @event.presenter.show_targets(policy: @policy, team: @team))
						@targets = create_fields(t)
					end
					if (tbl = @event.presenter.show_table(policy: @policy, team: @team, cal: @cal, rdx: @rdx))
						@table = create_table(tbl)
					end
					@submit = create_submit(close: :back, retlnk: back_link(default: anchor_lnk), submit:)
				end
			end

			format.ics do
				f_name   = "#{@event.team.to_s.parameterize}-#{@event.start_date}.ics"
				calendar = Calendar::ICalendar.new([ @event ], name: @event.team.to_s, host: request.base_url)
				send_data calendar.to_ics, filename: f_name, type: "text/calendar; charset=utf-8"
			end

			format.pdf do
				if @policy.export?
					response.headers["Content-Disposition"] = "attachment; filename=drill.pdf"
					pdf = event_to_pdf(helpers.event_pdf_header)
					send_data pdf.render(filename: "#{@event}.pdf", type: "application/pdf")
				end
			end
		end
	end

	# GET /events/1/load_chart
	def load_chart
		@policy = check_policy!(Calendar::EventPolicy, record: @event)

		header = helpers.event_header(cols: @event.kind_session? ? 3 : nil, chart: true)
		@chart = ModalPieComponent.new(header:, chart: @event.presenter.workload(params[:name]))
	end

	# GET /events/new
	def new
		get_event_context
		@policy = check_policy!(Calendar::EventPolicy, club: @club, team: @team)

		@event = Calendar::Event.prepare(
			team_id: @team&.id,
			club_id: @club&.id,
			kind: get_param(:kind),
			start_date: (get_param(:start_date) || Date.current).to_s
		)
		@season = @event.team&.season unless @event.team_id.to_i == 0
		@sport  = @event.team&.sport&.specific
		retlnk  = anchor_lnk

		if @event
			prepare_event_form(new: true)
		else
			redirect_to(retlnk, data: { turbo_action: "replace" })
		end
	end

	# GET /events/1/edit
	def edit
		@policy = check_policy!(Calendar::EventPolicy, record: @event)
		prepare_event_form(new: false)
	end

	# POST /events or /events.json
	def create
		get_event_context
		@policy = check_policy!(Calendar::EventPolicy, club: @club, team: @team)

		e_data = event_params.reverse_merge(club_id: @club&.id, team_id: @team&.id)
		@event = Calendar::Event.prepare(e_data)

		respond_to do |format|
			@event.rebuild(e_data)
			if @event.save
				cru_return(e_data)
				link_holidays
				c_notice = helpers.event_create_notice
				modal    = @event.kind_holiday?
				register_action(:created, c_notice[:message], url: event_path(rdx: 2), modal:)
				format.html { redirect_to @retlnk, notice: c_notice, data: { turbo_action: "replace" } }
				format.json { render :show, status: :created, location: @retlnk }
			else
				prepare_event_form(new: true)
				format.html { render :new, status: :unprocessable_entity }
				format.json { render json: @event.errors, status: :unprocessable_entity }
			end
		end
	end

	# PATCH/PUT /events/1 or /events/1.json
	def update
		@policy = check_policy!(Calendar::EventPolicy, record: @event)

		respond_to do |format|
			e_data   = event_params
			@athlete = Assignment.find_by_id(e_data[:athlete_id].presence)
			@event.rebuild(e_data)
			cru_return(e_data)

			if e_data[:athlete_assignment_ids].present?
				changed = check_attendance(e_data[:athlete_assignment_ids])
			elsif e_data[:task].present?
				changed = check_task(e_data[:task])
				@notice = @notice + @task.to_s if changed
			else
				seek_duplicate_event(e_data) if e_data[:copy].presence
				if @event.modified?
					if @event.save
						changed = true
						@retlnk = event_path
						@event.tasks.reload if e_data[:tasks_attributes]
					else
						prepare_event_form(new: false)
						format.html { render :edit, status: :unprocessable_entity }
						format.json { render json: @event.errors, status: :unprocessable_entity }
					end
				end
				changed = (check_stats(param_passed(:event, :stats_attributes)&.values&.first) || changed)
				changed = (check_stats(params[:outings]) || changed)
			end

			@notice = helpers.event_update_notice(@notice, changed:)
			register_action(:updated, @notice[:message], url: event_path(rdx: 2)) if changed && !e_data[:task].present?
			format.html { redirect_to @retlnk, notice: @notice, data: { turbo_action: "replace" } }
			format.json { render @retview, status: :ok, location: @retlnk }
		end
	end

	# DELETE /events/1 or /events/1.json
	def destroy
		@policy = check_policy!(Calendar::EventPolicy, record: @event)

		a_desc     = helpers.event_delete_notice
		team       = @event.team
		start_date = @event.start_date
		@event.destroy

		respond_to do |format|
			next_url = team&.id.to_i > 0 ? path_for(team) : events_path(start_date:)
			next_act = team&.id.to_i > 0 ? :show : :index
			register_action(:deleted, a_desc[:message])
			format.html { redirect_to next_url, action: next_act.to_sym, status: :see_other, notice: a_desc, data: { turbo_action: "replace" } }
			format.json { head :no_content }
		end
	end

	private

		# Context-driven routing methods
		def events_path(start_date:, season: nil)
			@team ?
				club_team_events_path(@club, @team, start_date:) :
				club_events_path(@club, season_id: season&.id, start_date:)
		end

		def event_path(rdx: @rdx) = path_for(@event.generic, cal: @cal, rdx:)

		def event_action_path(action, **opts)
			path_for(@event.generic, action:, cal: @cal, **opts)
		end

		def edit_event_path = event_action_path(:edit, season_id: @season&.id, cal: @cal)

		def new_event_path(kind = nil)
			return nil unless @policy.new?
			if @team
				new_path_for(@team, :event, kind:, cal: @cal)
			else
				new_path_for(@club, :event, kind:, season_id: @season&.id, cal: @cal)
			end
		end

		# Establish redirection & notice based on update kind
		def cru_return(e_data)
			if e_data[:task].present?
				@notice  = Training::Task.msg(:updated)
				@retview = :edit
				@retlnk  = edit_event_path
			elsif params[:event].present?
				@retview = :show
				@retlnk  = @event.kind_holiday? ? events_path(start_date: @event.start_date) : event_path

				if @event.modified?
					@notice = @event.msg(:updated, kind: @event.kind_label)
				elsif e_data[:athlete_assignment_ids].present?
					@notice = Calendar::Attendance.msg(:updated)
				elsif params[:event][:stats_attributes].present? || params[:outings].present?
					@notice = Stat.msg(:updated)
				else
					@notice = UI::Status.msg(:no_data)
				end
			end
		end

		# PDF export of @event content
		def event_to_pdf(header)
			p_header = header.is_a?(Array) ? header.take(2) : [ [ UI::Item.label(header.to_s) ] ]
			footer   = [ @event.team, @event.date_string ].compact.join(" ")
			pdf      = pdf_create(header: p_header, footer:, full_width: true)
			@event.presenter.pdf(self)
			pdf
		end

		# Establish context from params or @event
		def get_event_context
			@cal = get_param(:cal)
			if @event&.team
				@team = @event.team
				@club = @event.team.club
			else
				t_id  = get_param(:team_id)
				@team = Team.find(t_id) if t_id
				@club = @team ? @team.club : @event&.club || @club
			end
		end

		# Determine the right retlnk for a show/new operation
		def anchor_lnk
			if @cal && @event
				season = @event&.team&.season || @season
				events_path(season:, start_date: @event.start_date)
			elsif @team
				path_for(@team)
			else
				parent_path_for(@event.generic, season_id: @season&.id) || "/"
			end
		end

		# Prepare new/edit event form
		def prepare_event_form(new: nil)
			@header = create_fields(helpers.event_header(form: true, cols: @event.presenter.form_cols))
			@fields = create_fields(@event.presenter.form_fields(policy: @policy, team: @team, cal: @cal, new:))
			if (tbl = @event.presenter.form_table(policy: @policy, team: @team, cal: @cal, new:))
				@table = create_table(tbl)
			end

			unless new || @event.kind_holiday?
				if @event.kind_session?
					@btn_add = create_button({ kind: :add, label: Training::Task.act(:add), url: event_action_path(:add_task) }) if @policy.create?
					@drills  = @event.drill_list
				end
				@submit = create_submit(close: :back, retlnk: event_path)
			end
			@submit ||= create_submit(retlnk: @retlnk)
		end

		# Load @event before member actions
		def set_event
			eventid = get_param(:id) || get_param(:event_id)
			@event  = Calendar::Event.find_by_id(eventid)&.specific
			@sport  = @event&.team&.sport&.specific
			get_event_context
		end

		# Only allow a list of trusted parameters through
		def event_params
			params.require(:event).permit(
				:id, :cal, :club_id, :copy, :drill_id, :duration, :end_time, :name,
				:kind, :home, :homecourt_id, :hour, :kind_id, :location_id, :min,
				:p_for, :p_opp, :athlete_id, :rdx,
				:start_date, :start_time, :skill_id, :task_id, :team_id, :season_id,
				outings: {},
				stats_attributes: {},
				session_targets_attributes: [ :id, :priority, :event_id, :target_id, :_destroy, target_attributes: [ :id, :focus, :aspect, :concept ] ],
				athlete_assignment_ids: [],
				task: [ :id, :task_id, :order, :drill_id, :duration, :remarks, :retlnk ],
				tasks_attributes: [ :id, :order, :drill_id, :duration, :remarks, :_destroy ]
			)
		end
end
