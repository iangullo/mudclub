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

# app/helpers/events_helper.rb
# ================================================
# Event view render helpers
# ================================================
module EventsHelper
	# self explanatory
	def event_action_path(action, event: @event, cal: @cal, **opts)
		path_for(event.generic, action:, cal:, **opts)
	end

	# fields to display athlete's stats for an event
	def event_athlete_stats
		@sport.athlete_training_stats_show(@event, athlete_id: @athlete.id)
	end

	# FieldComponents for event attendance
	def event_attendance_header
		item = UI::Item
		res  = UI.header_start(icon: item.symbol_hash(:attendance), title: @team.nick, subtitle: @team.category.name)
		res[0] << item.gap
		res[1] << item.gap
		@event.presenter.header_top_right(res:, cal: @cal, rdx: @rdx)
		res << [ item.gap(0), item.string("#{@team.division.name} (#{@team.season.name})", cols: 5, align: :left) ]
		res << item.gap_row(cols: 6)
	end

	# FieldComponents to show an attendance form
	def event_attendance_form
		item = UI::Item
		res  = [ [
			item.gap(2),
			item.side_cell(@event.kind_match? ? @event.term(:match, :roster) : Calendar::Attendance.label, align: :left)
		] ]
		res << [
			item.gap(2),
			item.field(kind: :select_checkboxes, key: :athlete_assignment_ids, options: @team.athletes(on: @event.start_date).by_number)
		]
		res << [ item.hidden_input(:rdx, @rdx) ] if @rdx
		res << [ item.hidden_input(:team_id, @teamid) ] if @teamid
		res
	end

	# return fields to show a copy event form
	def event_copy
		item = UI::Item
		res  = event_header(form: true, teams: @teams)
		res.last << item.hidden_input(:copy, true)
		res.last << item.hidden_input(:duration, @event.duration)
		res.last << item.hidden_input(:id, @event.id)
		res.last << item.hidden_input(:rdx, @rdx) if @rdx
		res
	end

	# return adequate notice depending on @event kind
	def event_create_notice
		flash_message(@event.presenter.created_notice, "success")
	end

	# return adequate notice depending on @event kind
	def event_delete_notice
		flash_message(@event.presenter.deleted_notice)
	end

	# fields to display athlete's edit stats form for an event
	def event_edit_athlete_stats
		@sport.athlete_training_stats_form(@event, athlete_id: @athlete.id)
	end

	def event_form_data_options(event, title)
		if event.kind_match?
			{ controller: "match-location", title:, turbo_frame: "_top" }
		else
			{ controller: "mandatory-fields", title:, turbo_frame: "_top" }
		end
	end

	# return icon and top of fields definition
	def event_header(subtitle: nil, form: nil, cols: nil, chart: nil, teams: nil)
		@event.presenter.header(
			policy: @policy, user: current_user,
			subtitle:, form:, cols:, chart:, teams:,
			cal: @cal, rdx: @rdx, task: @task.present?
		)
	end

	# return icon and top of fields definition
	def event_index_title(team: nil, season: nil)
		item     = UI::Item
		title    = team ? team.nick : (season ? season.name : Calendar::I18n.label)
		subtitle = team ? team.category.name : Category.val(:all)
		res      = UI.header_start(icon: item.symbol_hash(:calendar), title:, subtitle:)
		res     += [ [ item.gap(1), item.string("#{team.division.name} (#{team.season.name})") ] ] if team
		res
	end

	# A Field Component with top link + table for events. obj is the parent object (season/team)
	# if it's a season, we need to reference everything to the userclub
	def event_list_table(obj)
		case obj
		when Club
			season_id = Season.latest.id
			events    = @club.upcoming_events
		when Team
			events    = obj&.events&.short_term
		else
			return []
		end

		item  = UI::Item
		title = [
			item.field(kind: :normal, value: Calendar::I18n.fld(:date), align: :center),
			item.field(kind: :normal, value: Calendar::I18n.fld(:time), align: :center),
			item.field(kind: :normal, value: Calendar::Event.label, cols: 4)
		]
		rows = event_rows(events:, season_id:)
		[ event_list_toprow(obj), [ item.table(title:, rows:, cols: 4) ] ]
	end

	# return pdf page header for exports based on event title
	def event_pdf_header
		club = @event&.team&.club || @event.club
		return [] unless club

		item = UI::Item
		row1 = [
			item.field(kind: :header_icon, value: club.logo, rows: 2), # col 0
			item.label(club.nick),                                     # col 1
			item.label(@event.kind_label, align: :center),             # col 2
			item.symbol(:calendar),                                    # col 3
			item.label(@event.date_string, align: :right)              # col 4
		]

		# col 0 is already occupied by club.logo (rowspan: 2)
		row2 =
			if @event.team
				[ item.label(@event.team.name, align: :left), item.gap ] # cols 1, 2
			else
				[ item.gap(cols: 2) ]                                    # cols 1, 2
			end

		row2 += [
			item.symbol(:clock),                                       # col 3
			item.label(@event.time_string, align: :right)              # col 4
		]

		[ row1, row2 ]
	end

	# return adequate notice depending on @event kind
	def event_update_notice(msg, changed: false)
		flash_message(@event.presenter.updated_notice(msg, changed:), changed ? "success" : "info")
	end

	private

		# define the toprow for an events list (just above the table itself)
		def event_list_toprow(obj)
			item      = UI::Item
			clubevent = obj.is_a?(Club)
			calendurl = clubevent ? club_events_path(obj, season_id: @season&.id) : club_team_events_path(obj.club, obj)
			toprow    = [
				item.button(
					{ kind: :link, symbol: :calendar, label: Calendar::I18n.label, size: "30x30", url: calendurl },
					class: "align-middle text-indigo-900"
				)
			]
			btn_add = new_event_button(obj)
			toprow << btn_add if btn_add

			unless clubevent
				toprow += [
					item.gap(8),
					item.button(
						{ kind: :link, symbol: :attendance, label: Calendar::Attendance.label, flip: true, size: "30x30", url: path_for(obj, action: :attendance), align: :right, frame: :modal },
						class: "align-middle text-indigo-900"
					)
				]
			end
			toprow
		end

		# return TableComponent @rows for events passed
		def event_rows(events:, season_id:)
			item = UI::Item
			rows = []
			events&.each do |event|
				next if season_id && event.kind_holiday? && event.team_id.to_i > 0 # show only general holidays in season events view

				url = path_for(event.generic, cal: @cal)
				row = { url:, frame: (event.kind_holiday? ? "modal" : "_top"), items: [] }
				row[:items] << item.field(kind: :normal, value: event.date_string, align: :center)
				row[:items] << item.field(kind: :normal, value: event.time_string(false), align: :center)
				event.to_hash.each_value do |row_f|
					n_row = event.kind_match? ? item.field(kind: :normal, value: row_f.to_s, cols: 1) : item.field(kind: :normal, value: event.to_s, cols: 4)
					row[:items] << n_row
				end
				row[:items] << item.button({ kind: :delete, url: row[:url], name: event.to_s }) if @policy&.destroy?
				rows << row
			end
			rows
		end

		# dropdown button definition to create a new Event
		def new_event_button(obj)
			return nil unless @policy&.new?

			item = UI::Item
			case obj
			when Club
				item.button({ kind: :add, url: new_path_for(@club, :event, kind: :holiday), frame: :modal })
			when Team
				button = {
					kind: :add,
					name: "add-event",
					options: %i[session match holiday].map do |kind|
						{ label: Calendar::Event.kind_label(kind), url: new_path_for(@team, :event, kind:), data: { turbo_frame: :modal } }
					end
				}
				item.dropdown(button, class: "bg-white")
			end
		end
end
