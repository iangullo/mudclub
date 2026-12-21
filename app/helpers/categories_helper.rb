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

# app/helpers/assignments_helper.rb
# ================================================
# View helpers for MudClub Category views
# ================================================
module CategoriesHelper
	# return icon and top of a view
	def category_header(title:, subtitle: @sport&.to_s, rows: 2, cols: nil)
		UI.header_start(icon: UI.symbol_hash(:category, namespace: "sport"), title:, subtitle:, rows:, cols:)
	end

	# Field definitions for category.show
	def category_show
		res = category_header(title: Category.label, subtitle: @category.name, cols: 4)
		res += [
			[
				item.gap(1),
				{ kind: :subtitle, value: @category.age_group, cols: 2 },
				{ kind: :subtitle, value: @category.sex, cols: 2 }
			],
			[
				item.gap(1),
				item.label(Stat.fld(:min, :short), align: :right),
				{ kind: :string, value: @category.min_years },
				item.label(Stat.fld(:max, :short)),
				{ kind: :string, value: @category.max_years }
			],
			[
				item.symbol(:rules, { namespace: :sport }, align: :right),
				{ kind: :string, value: @category.sport.specific.rules_options[@category.rules].first, cols: 4 }
			]
		]
		res
	end

	# return field definitions for forms
	def category_form(title:)
		res = category_header(title:, cols: 4)
		res += [
			[
				item.gap(1),
				{ kind: :text_box, key: :age_group, value: @category.age_group, placeholder: @category.label, size: 10, cols: 2, mandatory: { length: 3 } },
				{ kind: :select_box, key: :sex, options: Category.sex_options, value: @category.sex, cols: 2 }
			],
			[
				item.label(Stat.fld(:min, :short), align: :right),
				{ kind: :number_box, key: :min_years, min: 5, size: 3, value: @category.min_years, mandatory: { min: 5 }, align: :left },
				item.label(Stat.fld(:max, :short), align: :right),
				{ kind: :number_box, key: :max_years, min: 6, size: 3, value: @category.max_years, mandatory: { max: 99 } },
				item.gap(1)
			],
			[
				item.symbol(:rules, { namespace: :sport }, align: :right),
				{ kind: :select_box, key: :rules, options: @sport.rules_options, value: @category.rules ? @category.rules : @sport.try(:default_rules), cols: 4 }
			]
		]
		res
	end

	# return header for @categories TableComponent
	def category_table
		title = [
			{ kind: :normal, value: Category.fld(:name) },
			{ kind: :normal, value: Person.fld(:sex) },
			{ kind: :normal, value: Stat.fld(:min, :short) },
			{ kind: :normal, value: Stat.fld(:max, :short) }
		]
		title <<  item.button({ kind: :add, url: new_path_for(@sport.generic, :category), frame: :modal }) if @policy.new?

		rows = Array.new
		@categories.each { |cat|
			row = { url: edit_path_for(cat, owner: @sport.generic), frame: :modal, items: [] }
			row[:items] << { kind: :normal, value: cat.age_group }
			row[:items] << { kind: :normal, value: Person.t_path(:sex, "#{cat.sex}_short".to_sym) }
			row[:items] << { kind: :normal, value: cat.min_years, align: :right }
			row[:items] << { kind: :normal, value: cat.max_years, align: :right }
			row[:items] << item.button({ kind: :delete, url: path_for(cat, owner: @sport.generic), name: cat.name }) if @policy.destroy?
			rows << row
		}
		{ title:, rows: }
	end
end
