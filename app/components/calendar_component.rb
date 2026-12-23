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
#
# frozen_string_literal: true

# app/components/calendar_component.rb
# ================================================
# CalendarComponent - manage a calendar view as ViewComponent using TailwindCSS
# ================================================
# Each calendar is defined by:
#   => start_date: (expected to be the first day of a month)
#		=> events: list of events to be rendered. With each event object having:
#			=> start_time, end_time and kind
# optional: associated form object (if needed)
# ================================================

class CalendarComponent < ApplicationComponent
	EVENT_STYLES = {
		green:  { bg: "bg-green-300",  hover_bg: "hover:bg-green-700",  tooltip: "bg-green-700" },
		red:    { bg: "bg-red-300",    hover_bg: "hover:bg-red-700",    tooltip: "bg-red-700" },
		yellow: { bg: "bg-yellow-300", hover_bg: "hover:bg-yellow-700", tooltip: "bg-yellow-700" },
		blue:   { bg: "bg-blue-300",   hover_bg: "hover:bg-blue-700",   tooltip: "bg-blue-700" },
		gray:   { bg: "bg-gray-300",   hover_bg: "hover:bg-gray-700",   tooltip: "bg-gray-700" }
	}.freeze

	# start calendar
	def initialize(anchor: nil, obj: nil, start_date:, user: nil, create_url: nil, events: nil)
		@oscope_cls = "bg-gray-500 text-gray-100 text-center"
		@iscope_cls = "bg-gray-100 text-gray-500 text-center"
		@input      = { obj:, start_date:, user: }
		@anchor     = anchor[:url].presence || request.path
		@rdx        = anchor[:rdx].presence
		@events     = events || obj&.events
		@start_date = start_date || Date.current
		@user       = user
		set_date_limits(obj:)
		@cells      = new_canvas(start_date:)
		@back_link  = set_back_button
		@fwd_link   = set_fwd_button
		parse_events(obj:, create_url:)
	end

	private
		# add create event buttons to empty canvas cells
		def add_empty_buttons(obj:, create_url:)
			@add_btn   = []
			clubevent = (obj.class==Club) && (@user.admin? || @user.manager?)
			1.upto(@c_rows) do |i|
				row  = []
				cday = Date.current
				1.upto(@c_cols) do |j|
					if @cells[i][j][:events].empty? && @cells[i][j][:date]>=cday # add a create_event button
						row[j] = add_event_button(obj:, clubevent:, i:, j:, create_url:)
					else
						row[j] = nil
					end
					@add_btn[i] = row
				end
			end
		end

		# dropdown button definition to create a new Event
		def add_event_button(obj:, clubevent: nil, i:, j:, create_url:)
			return nil if (@cells[i][j][:date] > @e_date) || (@cells[i][j][:date] < @s_date)
			c_url  = "#{create_url}?event[start_date]=#{@cells[i][j][:date]}&event[cal]=true"
			c_url += "&event[rdx]=#{@rdx}" if @rdx
			cname  = "add_btn_#{i}_#{j}"
			b_hash = { kind: :add, name: cname }
			if clubevent # new Club event
				b_url = "#{c_url}&event[kind]=rest&event[team_id]=0"
				ButtonComponent.new(**b_hash.merge(url: b_url, frame: :modal))
			else # new team event
				button = b_hash.merge({ options: [] })
				button[:options] << cal_new_opts(:session, c_url)
				button[:options] << cal_new_opts(:match, c_url)
				button[:options] << cal_new_opts(:holiday, c_url)
				DropdownComponent.new(button)
			end
		end

		# url for_date on top of the @anchor
		def anchor_url(for_date)
			res  = "#{@anchor.split('?').first}?start_date=#{for_date}"
			res += "&rdx=#{@rdx}" if @rdx
			res
		end

		def cal_new_opts(kind, c_url)
			{
				label: Calendar::Event.kind_label(kind),
				url:   "#{c_url}&event[kind]=#{kind}",
				data:  { turbo_frame: :modal }
			}
		end
		# determine event_color & url depending on event kind and parameters
		def c_event_init(event:)
			b_color       = "gray"  # default
			c_event       = { id: event.id }
			c_event[:url] = event_path(event)
			s_event       = event.specific

			case event.kind.to_sym
			when :match
				sc = s_event.total_score	# our team first
				c_event[:symbol] = { concept: :match, options: { namespace: event&.team&.sport&.name || "sport" } }
				c_event[:home]   = s_event.home? ? sc[:ours] : sc[:opps]
				c_event[:away]   = s_event.home? ? sc[:opps] : sc[:ours]
				b_color =
					if sc[:ours][:points] > sc[:opps][:points]
						"green"
					elsif sc[:ours][:points] < sc[:opps][:points]
						"red"
					else
						"yellow"
					end
			when :session, :training, :train
				c_event[:symbol] = { concept: :session, options: { namespace: "sport" } }
				c_event[:label]  = s_event.to_s
				c_event[:time]   = event.time_string(true)
				if @user && s_event.has_athlete?(@user.person)
					c_event[:url]  = "/events/#{event[:id]}/player_stats?retlnk=#{@anchor}"
					c_event[:data] = { turbo_frame: :modal }
				end
				b_color          = "blue"
			when :holiday, :rest
				c_event[:symbol] =  { concept: :rest, options: { namespace: "sport" } }
				c_event[:label]  = s_event.to_s
				c_event[:data]   = { turbo_frame: :modal }
				b_color          = "gray"
			end

			styles = EVENT_STYLES[b_color.to_sym]
			c_event[:b_class] = [
				styles[:bg], "text-sm rounded-lg border",
				"hover:text-white", styles[:hover_bg], "relative group"
			].join(" ")
			c_event[:t_class] = [
				styles[:tooltip],
				"rounded-lg px-2 py-1 text-white text-sm whitespace-nowrap",
				"border border-gray-200 shadow-md",
				"absolute z-20 top-full left-1/2 -translate-x-1/2 mt-1",  # ← CRITICAL
				"opacity-0 pointer-events-none",                          # base
				"group-hover:opacity-100 group-hover:pointer-events-auto", # hover
				"transition-opacity duration-150"
			].join(" ")
			c_event[:l_class] = "hover:text-white #{styles[:hover_bg]}"
			c_event[:symbol][:options][:size] = "30x30"
			c_event
		end

		# cells of canvas have strong dependency on calendar scope
		def canvas_cells(f_date:)
			@cells = []	# prepare cell canvas (organized as [row][column])
			1.upto(@c_rows) do |i| # one cell per day
				row = []	# new calendar row
				1.upto(@c_cols) do |j|
					in_scope = (f_date.month==@start_date.month)
					n_cell = { c_class: (in_scope ? @iscope_cls : @oscope_cls), date: f_date, events: [] }
					row[j] = n_cell	# add new cell to the row
					f_date = f_date + 1 # check next day
				end
				@cells[i] = row	# add row
			end
			@cells
		end

		# polymorphic event path route calculator
		def event_path(event = @event)
			lnk  = "/clubs/#{event.club_id}"
			lnk += "/teams/#{event.team_id}" if event.team_id?
			lnk += "/events/#{event.id}?cal=true"
			lnk += "&rdx=#{@rdx}" if @rdx
			lnk
		end

		# returns cell for a specific date
		def get_cell(e_date:)
			1.upto(@c_rows) do |i|
				@cells[i].each do |e_cell|
					return e_cell if e_cell and e_cell[:date]==e_date # found it!
				end
			end
			nil
		end

		# prepare row/column canvas of @cells depending on
		# calendar view start_date:
		def new_canvas(start_date:)
			@c_month = start_date.month
			@c_cols  = 7	# 7 days per week
			f_date = start_date.at_beginning_of_month
			f_date = f_date.prev_occurring(:monday) unless f_date.wday==1
			l_date = start_date.at_end_of_month
			l_date = l_date.next_occurring(:sunday) unless l_date.wday==7
			@c_rows = ((l_date - f_date)/@c_cols).ceil
			@dayname = []	# host day names
			1.upto(@c_cols) { |j| @dayname << Calendar::I18n.val(:daynames_short)[j] if @c_cols > 1 }
			@cells   = canvas_cells(f_date:)
		end

		# Parse a collection of Events and map to the canvas
		def parse_events(obj: nil, create_url: nil)
			@events.each do |event|	# find the day for each event
				e_cell = get_cell(e_date: event.start_date)
				if e_cell
					c_event = c_event_init(event:)
					e_cell[:events] << c_event
				end
			end if @events
			add_empty_buttons(obj:, create_url:) if obj && create_url
		end

		# return backbutton if we do not exceed beginning of events season
		def set_back_button
			if @s_date
				c_date = @cells[1][1][:date]
				return nil if c_date <= @s_date	# we have reached beginning of season
			end
			ButtonComponent.new(kind: :back, label: "", url: anchor_url(@start_date - 1.month))
		end

		# define the first valid calendar date for the parent object (team/Club)
		def set_date_limits(obj:)
			if obj.is_a?(Team)
				season = obj.season
			else # let's try to get it from the events list
				season = @events.present? && @events.last.team ? @events.last.team.season : Season.latest
			end
			@s_date = season.start_date
			@e_date = season.end_date
		end

		# return fwdbutton depending on end_date
		def set_fwd_button
			if @e_date
				c_date = @cells.last.last[:date]
				return nil if c_date >= @e_date	# we have reached end of season
			end
			ButtonComponent.new(kind: :forward, label: "", url: anchor_url(@start_date + 1.month))
		end
end
