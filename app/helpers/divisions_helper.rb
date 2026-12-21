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

# app/helpers/divisions_helper.rb
# ================================================
# View helpers for MudClub Divisions
# ================================================
module DivisionsHelper
	# return icon and top of fields definition
	def division_header(title:, subtitle: @sport&.to_s, cols: nil)
		UI.header_start(icon: UI.symbol_hash(:division, namespace: "sport"), title:, subtitle:, rows: 2, cols:)
	end

	def division_show
		division_header(title: Division.label, subtitle: @division.name)
	end

	# return definition @fields for forms
	def division_form(action)
		@submit = SubmitComponent.new(submit: :save)
		res = division_header(title: Division.act(action.to_sym))
		res << [ item.gap, { kind: :text_box, key: :name, value: @division.name, placeholder: @division.fld(:name), mandatory: { length: 3 } } ]
	end

	# return table for @divisions TableComponent
	def division_table
		title = [ { kind: :normal, value: Division.fld(:name) } ]
		title << item.button({ kind: :add, url: new_path_for(@sport.generic, :division), frame: :modal }) if @policy.new?

		rows = Array.new
		@divisions.each do |div|
			row = { url: edit_path_for(div, owner: @sport.generic), frame: :modal, items: [] }
			row[:items] << { kind: :normal, value: div.name }
			row[:items] << item.button({ kind: :delete, url: path_for(div, owner: @sport.generic, rdx: @rdx), name: div.name }) if @policy.destroy?
			rows << row
		end
		item.table(title:, rows:, align: :center)
	end
end
