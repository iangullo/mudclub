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

# app/helpers/slots_helper.rb
# ================================================
# View helpers for timetable slot pages
# ================================================
module SlotsHelper
	def render_chunk_cell(chunk, slice)
		base_classes = "text-center"

		if chunk[:slot]
			render_slot_chunk(chunk, base_classes)
		elsif chunk[:gap]
			render_gap_chunk(chunk, slice, base_classes)
		else
			render_empty_chunk(chunk, slice, base_classes)
		end
	end

	# return icon and top of definition
	def slot_header(title:, subtitle: nil)
		icon = symbol_hash(:timetable)
		res  = UI.header_start(icon:, title:, subtitle:)
		res
	end

	# return definition @fields for forms
	def slot_form(title:)
		res = slot_header(title:, subtitle: @season&.name)
		res << [
			item.symbol(:team),
			{ kind: :select_collection, key: :team_id, options: @club.teams.where(season_id: @season.id), value: @slot.team_id, cols: 2 }
		]
		res << [
			item.symbol(:location),
			{ kind: :select_collection, key: :location_id, options: @locations, value: @slot.location_id, cols: 2 }
		]
		res << [
			item.symbol(:calendar),
			{ kind: :select_box, key: :wday, value: @slot.wday, options: weekdays },
			{ kind: :time_box, hour: @slot.hour, mins: @slot.min, mandatory: true }
		]
		res << [
			item.symbol(:clock),
			{ kind: :number_box, key: :duration, min: 60, max: 120, step: 15, size: 3, value: @slot.duration, units: Calendar::I18n.fld(:mins), mandatory: { min: 60 } }
		]
		res.last << item.hidden_input(:season_id, @season.id)
		res.last << item.hidden_input(:rdx, @rdx) if @rdx
		res
	end

	# search bar for slots index
	def slot_search_bar(full = false)
		l_opts   = @locations.practice.select(:id, :name)
		l_filter = { kind: :search_collection, key: :location_id, options: l_opts, value: @location.id }
		fields   = [ l_filter, item.hidden_input(:club_id, @club.id) ]
		if full
			s_filter = { kind: :search_collection, key: :season_id, options: Season.real, value: @season&.id }
			fields = [ s_filter ] + fields
			res = []
		else
			fields << item.hidden_input(:season_id, @seasonid)
			res = [ item.gap(1) ]
		end
		res << { kind: :search_box, url: club_slots_path(@club, rdx: @rdx), fields: }
	end

	# fields for individual slot views
	def slot_show
		res = [
			[ item.symbol(:category, { namespace: "sport" }), item.string(@slot.team.category.name, cols: 2) ],
			[ item.symbol(:division, { namespace: "sport" }), item.string(@slot.team.division.name, cols: 2) ],
			[ item.symbol(:location), item.string(@slot.court, cols: 2) ],
			[ item.symbol(:calendar), item.string(@slot.to_s, cols: 2) ]
		]
		res << [ item.gap(cols: 2), item.button({ kind: :delete, url: path_for(@slot), name: @slot.to_s }, align: :right) ] if @policy.destroy?
		res
	end

	private
		def render_slot_chunk(chunk, base_classes)
			slot = chunk[:slot]
			classes = "#{base_classes} bg-blue-300 align-center rounded-lg hover:text-white hover:bg-blue-700 cursor-pointer border border-blue-500"
			lclass  = "text-xs"

			content_tag(:td,
				class: classes,
				rowspan: chunk[:rows],
				colspan: chunk[:cols],
				data: { controller: "hover", action: "click->modal#open" }) do
				link_to(path_for(slot),
								class: "block p-1",
								data: { turbo_frame: :modal }) do
					safe_join([
						content_tag(:div, slot.team.to_s, class: "font-semibold #{lclass} md:text-sm"),
						(slot.team.to_s != slot.team.category.to_s ?
							content_tag(:div, slot.team.category.to_s, class: lclass) : nil),
						content_tag(:div, slot.team.division.to_s, class: lclass),
						content_tag(:div, slot.to_s(false), class: lclass)
					].compact)
				end
			end
		end

		def render_gap_chunk(chunk, slice, base_classes)
			content_tag(:td,
				class: base_classes,
				rowspan: chunk[:rows],
				colspan: chunk[:cols]) do
				if chunk[:wday] && slice[:time]
					safe_join([
						content_tag(:div, chunk[:wday], class: "font-medium hidden md:block"),
						content_tag(:div, "#{slice[:time].strftime('%H:%M')}", class: "text-xs")
					])
				else
					content_tag(:span, "", class: "text-xs")
				end
			end
		end

		def render_empty_chunk(chunk, slice, base_classes)
			content_tag(:td,
				class: base_classes,
				rowspan: chunk[:rows],
				colspan: chunk[:cols]) do
				if chunk[:wday] && slice[:time]
					content_tag(:div, "#{chunk[:wday]} #{slice[:time].strftime('%H:%M')}",
										class: "text-xs text-gray-300")
				else
					content_tag(:span, "", class: "text-xs")
				end
			end
		end

		# returns an array with weekday names and their id
		def weekdays
			res =[]
			1.upto(5) { |i|res << [ Calendar::I18n.val(:daynames)[i], i ] }
			res
		end
end
