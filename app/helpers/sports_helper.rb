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

# app/helpers/sports_helper.rb
# ================================================
# View helpers for MudClub sports
# ================================================
module SportsHelper
	# sports page for admins
	def sports_table
		title = [ { kind: :normal }, { kind: :normal, value: Sport.label }, { kind: :normal, value: Team.label(:plural) } ]
		# title << item.button({kind: :add, url: new_sport(rdx: @rdx), frame: :modal}) if @policy.new?
		rows = Array.new
		Sport.all.each { |sport|
			row = { url: path_for(sport), items: [] }
			row[:items] << item.symbol(:icon, { namespace: sport&.name, size: "20x20" }, align: :center, class: "border p-1")
			row[:items] << { kind: :normal, value: sport.to_s, align: :center }
			row[:items] << { kind: :normal, value: sport.teams.count, align: :center }
			# row[:items] << item.button({kind: :delete, url: row[:url], name: sport.to_s}) if @policy.destroy?
			rows << row
		}
		{ title:, rows: }
	end

	# show sport & related objects
	def sports_show
		res = UI.header_start(icon: symbol_hash("icon", namespace: @sport.name), title: @sport.label, subtitle: @sport.to_s)
		res << [
			item.button({ kind: :jump, symbol: sport_symbol("rules"), url: rules_sport_path(@sport, rdx: @rdx), label: Sport.fld(:rules), frame: :modal }, align: :center),
			item.button({ kind: :jump, symbol: sport_symbol("category"), url: sport_categories_path(@sport, rdx: @rdx), label: Category.label(:plural), frame: :modal }, align: :center),
			item.button({ kind: :jump, symbol: sport_symbol("division"), url: sport_divisions_path(@sport, rdx: @rdx), label: Division.label(:plural), frame: :modal }, align: :center)
		]
		res
	end

	# sports edit fields
	def sports_form(title:)
		res = UI.header_start(icon: sport_symbol("category"), title:)
		res << [
				{ kind: :text_box, value: @sport.to_s, mandatory: { length: 3 } }
			]
		res.last << item.hidden_input(:rdx, @rdx) if @rdx
		res
	end

	# common title block for all rules views
	def sport_rules_header(title)
		UI.header_start(icon: sport_symbol("rules"), title:, subtitle: @sport.to_s)
	end

	# show sport & related objects
	# sport rules limits are read as:
	# {rules: {roster: {max:, min:}, playing: {max:, min:}, periods: {regular:, extra:}, duration: {regular:, extra:}, outings: {first:, max:, min:}}}
	def sports_rules
		@sport.rules_limits
	end

	def sport_symbol(concept, namespace: :sport, type: :icon, variant: :default, css: nil, size: nil)
		symbol_hash(concept, namespace:, type:, variant:, css:, size:)
	end
end
