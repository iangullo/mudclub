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

# app/helpers/locations_helper.rb
# ================================================
# View helpers for location pages
# ================================================
module LocationsHelper
	# return fields definition @title for forms
	def location_form(title:)
		res = location_header(title:)
		res << [ { kind: :text_box, key: :name, value: @location.name, placeholder: Location.val(:default), mandatory: { length: 3 } } ]
		res << [
			item.symbol("gmaps"),
			{ kind: :text_box, key: :gmaps_url, value: @location.gmaps_url, placeholder: Location.fld(:google_maps, :short) }
		]
		res << [
			item.symbol("training", { namespace: "sport" }),
			{ kind: :label_checkbox, key: :practice_court, label: Location.fld(:training_court) }
		]
		res.last << item.hidden_input(:club_id, @club.id) if @club
		res.last << item.hidden_input(:rdx, @rdx) if @rdx
		res
	end

	# return table for @locations TableComponent
	def location_table(locations: @locations)
		title  = [
			{ kind: :normal, value: Location.fld(:name) },
			{ kind: :normal, value: Location.fld(:kind), align: :center },
			{ kind: :normal, value: Location.label(:short) }
		]
		title << item.button({ kind: :add, url: new_path_for(@club, :location), frame: :modal }) if @policy.new?

		rows = Array.new
		locations.each { |loc|
			url = path_for(loc)
			row = { url:, frame: :modal, items: [] }
			row[:items] << { kind: :normal, value: loc.name }
			row[:items] << (loc.practice_court ? item.symbol("training", { namespace: "sport" }, align: :center) : item.symbol("home", align: :center))
			if loc.gmaps_url
				row[:items] << item.button({ kind: :location, symbol: "gmaps", align: :center, url: loc.gmaps_url }, align: :center)
			else
				row[:items] << { kind: :normal, value: "" }
			end
			row[:items] << item.button({ kind: :delete, url:, name: loc.name }) if @policy.destroy?
			rows << row
		}
		{ title:, rows: }
	end

	# specific search bar to search through drills
	def location_search_bar(search_in:, scratch: nil, cols: nil)
		session.delete("location_filters") if scratch
		fields = [
			{ kind: :search_text, key: :name, placeholder: Location.fld(:name), value: (params[:name].presence || session.dig("location_filters", "name")), size: 10 },
			item.hidden_input(:club_id, @club.id)
		]
		[ { kind: :search_box, url: search_in, fields:, cols: 2 } ]
	end

	def location_show
		res = location_header(title: @location.name)
		if @location.gmaps_url.present?
			res << [ item.button({ kind: :location, symbol: "gmaps", url: @location.gmaps_url, label: Location.val(:see) }) ]
		else
			res << [ { kind: :text, value: Location.val(:none) } ]
		end
		res << [ (@location.practice_court ? item.symbol("training", { namespace: "sport" }) : item.symbol("home")) ]
	end

	# return icon and top of fields definition
	def location_header(title:)
		icon   =  user_in_club? ? @club&.logo : symbol_hash("location")
		UI.header_start(icon:, title:)
	end
end
