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

# app/models/core/sport/limits_table.rb
# ================================================
# Generic way to view/edit sport rules limits. Relies
# on speciific, catalog-driven implementations to render.
# ================================================
class Sport
	class LimitsTable
		def initialize(sport)
			@sport = sport
		end

		# edit: false — read-only reference table
		# edit: true  — future: number_box cells keyed "#{rule}_#{field[:key]}"
		def render(edit: false)
			return render_edit if edit
			[ *header_rows, *rule_rows ]
		end

		private
			def fields     = @sport.limit_fields
			def rules      = @sport.rules.enum.each_key
			def limits     = @sport.limits
			def groups     = @sport.limit_groups
			def subgroups  = @sport.limit_sub_groups

			def header_rows
				has_sub = fields.any? { |f| f[:sub_group] }
				rows_n  = has_sub ? 3 : 2
				grouped = fields.group_by { |f| f[:group] }

				top = [ { kind: :top_cell, value: @sport.fld(:rules), rows: rows_n, align: :center } ]
				grouped.each do |grp, gf|
					grp_has_sub = gf.any? { |f| f[:sub_group] }
					top << {
						kind:  :top_cell,
						value: groups[grp],
						cols:  gf.size,
						rows:  grp_has_sub ? 1 : rows_n - 1,
						align: :center
					}
				end

				return [ top, label_row ] unless has_sub

				mid = []
				grouped.each do |_grp, gf|
					next unless gf.any? { |f| f[:sub_group] }
					gf.group_by { |f| f[:sub_group] }.each do |sub, sf|
						mid << {
							kind:  :top_cell,
							value: subgroups[sub],
							cols:  sf.size,
							align: :center
						}
					end
				end

				[ top, mid, label_row ]
			end

			def label_row
				fields.map do |f|
					{ kind: :top_cell, value: f[:label], align: :center }
				end
			end

			def rule_rows
				rules.map do |rule|
					rl = limits[rule]
					[
						{ kind: :normal, value: @sport.t_path(:rules, :values, rule), align: :left, class: "border" },
						*fields.map { |f| cell_for(rl, f) }
					]
				end
			end

			def cell_for(limit, field)
				value   = limit&.dig(*field[:path])
				display = value.nil? ? "-" : format_value(value, field[:kind])
				UI::Item.normal_cell(display)
			end

			def format_value(value, kind)
				case kind
				when :minutes then value.to_i / 60
				when :count   then value.to_i
				else               value
				end
			end

			def render_edit
				raise NotImplementedError, "editable limits table pending"
			end
	end
end
