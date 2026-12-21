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

# app/models/core/stat/key.rb
# ================================================
# Handle processing of catalog keys for Stats
# ================================================
class Stat
	module Key
		module_function

		# Parse "<owner>_<period>_<concept>".
		# Returns [owner_string, period_id, concept_string] or nil.
		# Period accepts both the numeric id ("3") and the catalog key ("q3").
		def parse(sport, key)
			parts = key.to_s.split("_")

			case parts.size
			when 3
				owner, period_str, concept = parts
				period = resolve_period(sport, period_str)
				return nil if period.nil?
				[ owner, period, concept ]
			when 2
				owner, tail = parts

				# Outings format: "<uuid>_qN". The qN suffix is both the period
				# key (periods catalog) and the concept key (statistics catalog).
				if tail.match?(/\Aq\d+\z/)
					period = resolve_period(sport, tail)
					return [ owner, period, tail ] if period
				end

				# Legacy "<player_id>_<concept>"
				Deprecated.warn!(:Stat, :check_stats)
				[ owner, 0, tail ]
			end
		end

		def resolve_period(sport, period_str)
			return period_str.to_i if period_str.match?(/\A\d+\z/)
			sport.catalog(:periods).enum[period_str.to_sym]
		end
	end
end
