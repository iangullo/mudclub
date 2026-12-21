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

# app/models/calendar/event/presenter.rb
# ================================================
# Base Event presenter hooks - unspecialised
# ================================================
class Calendar::Event::Presenter
	include Rails.application.routes.url_helpers
	include RoutingHelper

	attr_reader :event
	def initialize(event) = @event = event
	def item = UI::Item

	# return icon and top field definitions for event views
	def header(policy: nil, user: nil, subtitle: nil, form: false, cols: nil, chart: false, teams: nil, cal: nil, rdx: nil, task: false)
		if teams
			t_id = team ? team.id : teams.first[:id]
			copy = true
			res  = UI.header_start(icon: event.symbol, title: event.title(copy: true), rows: title_rows, cols:)
			res << [ item.field(kind: :select_collection, key: :team_id, options: teams, value: t_id, cols:) ]
		else
			res = UI.header_start(icon: event.symbol, title: event.title(show: true), rows: title_rows, cols:)
			res.last << item.gap
			header_fragments(res:, policy:, user:, cols:, form:, subtitle:, chart:, cal:)
		end
		header_top_right(res:, form:, copy:, cal:, rdx:, task:)
		res
	end

	# common top_right fields for event headers
	def header_top_right(res:, form: false, copy: false, task: false, cal: nil, rdx: nil)
		if form
			header_form_right(res, copy:, cal:, rdx:)
		else
			header_show_right(res, task:, cal:, rdx:)
		end
	end

	# No-op defaults — subclasses override only what they need.
	def form_fields(policy: nil, team: nil, new: false, **) = []
	def form_table(policy: nil, team: nil, new: false, **)  = nil
	def header_fragments(res:, policy: nil, user: nil, **)  = res
	def pdf(_pdf_context)                                   = nil
	def show_fields(policy: nil, team: nil, **)             = []
	def show_targets(policy: nil, team: nil, **)            = nil
	def show_table(policy: nil, team: nil, **)              = nil

	# Layout hints
	def has_time?  = true
	def form_cols  = nil
	def show_cols  = nil
	def title_rows = nil

	# Flash helpers
	def created_notice = notice(:created) + notice_suffix
	def deleted_notice = notice(:deleted) + notice_suffix

	def updated_notice(initial, changed:)
		return UI::Status.msg(:no_data) unless changed
		return initial if initial == notice(:updated)
		initial + notice_suffix
	end

	private

		def category = @category ||= team&.category
		def club     = @club     ||= team&.club || @event.club
		def division = @division ||= team&.division
		def location = @location ||= @event.location
		def season   = @season   ||= team&.season
		def sport    = @sport    ||= team&.sport&.specific
		def team     = @team     ||= @event.team

		# self explanatory
		def event_action_path(action, cal: nil, **opts)
			path_for(event.generic, action:, cal:, **opts)
		end

		def event_hidden_inputs(team_id: event.team_id, cal: nil, rdx: nil)
			res = []
			res << item.hidden_input(:team_id, team_id) if team_id
			res << item.hidden_input(:cal, cal)         if cal
			res << item.hidden_input(:rdx, rdx)         if rdx
			res << item.hidden_input(:kind, event.kind) if event
			res
		end

		def header_form_right(res, copy: nil, cal: nil, rdx: nil)
			default_date = event.start_date || Date.current
			team_event   = event.team_id.to_i > 0
			res[0] << item.symbol(:calendar)
			res[0] << item.field(
				kind: :date_box,
				key: :start_date,
				s_year: team_event ? team.season.start_date : default_date,
				e_year: team_event ? team.season.end_year : nil,
				value: default_date
			)
			if has_time?
				res[1] ||= []
				res[1] << item.symbol(:clock)
				res[1] << item.field(kind: :time_box, key: :hour, hour: event.hour, mins: event.min, mandatory: true)
			end
			res << event_hidden_inputs(team_id: copy ? nil : event.team_id, cal:, rdx:)
			res
		end

		def header_show_right(res, task: false, cal: nil, rdx: nil)
			res[0] << item.button({
				kind: :link,
				symbol: UI.symbol_hash(:calendar),
				url: path_for(event.generic, format: :ics),
				title: Calendar::Event.act(:add)
			})
			res[0] << item.string(event.date_string)
			if has_time?
				res[1] ||= []
				res[1] << item.gap if task
				res[1] << item.symbol(:clock, { title: Calendar::I18n.fld(:time) })
				res[1] << item.string(event.time_string)
			end
		end

		def notice(verb)  = Calendar::Event.msg(verb, kind: event.kind_label)
		def notice_suffix = ": #{event.to_s(style: "notice")}"


		def s_label(stat, short: true)
			sport.statistics.val(stat, short ? :short : :label)
		end
end
