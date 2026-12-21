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
# Manage Basketball Rules
module Rules
	class BasketballConfig
		def initialize(sport)
			@sport = sport
		end

		def rules_limits
			res    = rules_limits_title
			limits = @sport.limits
			@sport.rules.enum.each_key do |rule|
				res << rules_limits_row(rule, limits[rule])
			end
			res
		end

		private
			def normal_cell(value, css: nil)
				::UI::Item.normal_cell(value, css:)
			end

			def topcell(value, cols: nil, rows: nil, align: :center)
				::UI::Item.top_cell(value, cols:, rows:, align:)
			end

			def rules_limits_title
				k_max = Stat.fld(:max, :short)
				k_min = Stat.fld(:min, :short)
				k_qty = Stat.fld(:max, :short)

				[
					[
						topcell(@sport.fld(:rules), rows: 3),
						topcell(@sport.term(:period, :plural), cols: 4),
						topcell(Team.fld(:roster), cols: 2, rows: 2),
						topcell(@sport.t_path(:outings, :playing), cols: 2, rows: 2),
						topcell(@sport.t_path(:outings, :quarter), cols: 3, rows: 2)
					],
					[
						topcell(@sport.t_path(:periods, :regular), cols: 2),
						topcell(@sport.t_path(:periods, :extra), cols: 2)
					],
					[
						topcell(@sport.term(:period, :short)),
						topcell(k_qty),
						topcell(@sport.t_path(:periods, :values, :ot_short)),
						topcell(k_qty),
						topcell(k_max),
						topcell(k_min),
						topcell(k_max),
						topcell(k_min),
						topcell(@sport.t_path(:outings, :first)),
						topcell(k_max),
						topcell(k_min)
					]
				]
			end

			def rules_limits_row(rule, limit)
				g_cls  = "border"
				n_cls  = "#{g_cls} text-center"
				r_per  = limit[:periods]
				r_dur  = limit[:duration]
				r_ros  = limit[:roster]
				r_play = limit[:playing]
				r_out  = limit[:outings] || { first: "N/A", min: "N/A", max: "N/A" }
				[
					normal_cell(@sport.t_path(:rules, :values, rule), css: g_cls),
					normal_cell(r_per[:regular], css: n_cls),
					normal_cell(r_dur[:regular] / 60, css: n_cls),
					normal_cell(r_per[:extra], css: n_cls),
					normal_cell(r_dur[:extra] / 60, css: n_cls),
					normal_cell(r_ros[:max], css: n_cls),
					normal_cell(r_ros[:min], css: n_cls),
					normal_cell(r_play[:max], css: n_cls),
					normal_cell(r_play[:min], css: n_cls),
					normal_cell(r_out[:first] || r_out["first"], css: n_cls),
					normal_cell(r_out[:max]   || r_out["max"], css: n_cls),
					normal_cell(r_out[:min]   || r_out["min"], css: n_cls)
				]
			end
	end
end
