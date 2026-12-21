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

# app/helpers/seasons_helper.rb
# ================================================
# View helpers for season pages
# ================================================
module SeasonsHelper
	# return HeaderComponent @fields for forms
	def season_form(title:, cols: nil)
		res = season_header(title:, cols:)
		res << [ { kind: :subtitle, value: @season.name } ]
		res << [
			item.label(Calendar::I18n.fld(:start), align: :right),
			{ kind: :date_box, key: :start_date, s_year: 2020, value: @season.start_date }
		]
		res << [
			item.label(Calendar::I18n.fld(:end), align: :right),
			{ kind: :date_box, key: :end_date, s_year: 2020, value: @season.end_date }
		]
		res
	end

	# table for mudclub seasons
	def season_table(seasons: @seasons)
		title = [
			{ kind: :normal, value: Season.label, align: :center },
			{ kind: :normal, value: Team.label(:plural), align: :center },
			{ kind: :normal, value: Membership.kind_label(:athlete, :short), align: :center }
		]
		title << item.button({ kind: :add, url: new_season_path(rdx: @rdx), frame: :modal }) if @policy.new?

		rows = Array.new
		seasons.each do |season|
			row = { url: path_for(season), items: [], frame: :modal }
			row[:items] << { kind: :normal, value: season.name, align: :center }
			row[:items] << { kind: :normal, value: season.teams.count, align: :center }
			row[:items] << { kind: :normal, value: Assignment.where(team: season.teams).of_kind(:athlete).uniq.count, align: :center }
			row[:items] << item.button({ kind: :delete, url: row[:url], name: season.to_s }) if @policy.destroy?
			rows << row
		end
		{ title:, rows: }
	end

	# return HeaderComponent @fields for forms
	def season(cols: nil)
		res = season_header(title: @season.label, cols:)
		res << [ { kind: :subtitle, value: @season.name } ]
		res << [
			item.label(Calendar::I18n.fld(:start), align: :right),
			{ kind: :text, value: @season.start_date }
		]
		res << [
			item.label(Calendar::I18n.fld(:end), align: :right),
			{ kind: :text, value: @season.end_date }
		]
		res
	end


	# return icon and top of HeaderComponent
	def season_header(icon: symbol_hash(:calendar), title:, cols: nil)
		UI.header_start(icon:, title:, cols:)
	end
end
