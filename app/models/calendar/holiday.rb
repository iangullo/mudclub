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

# app/models/calendar/holiday.rb
# ================================================
# Calendar::Event overrides for Calendar::Holiday events
# ================================================
class Calendar::Holiday < Calendar::Event
	# presenter hook
	def presenter = @presenter ||= Presenter.new(self)

	# return name of assocatied symbol
	def symbol
		concept   = "holiday"
		namespace = "sport"
		{ concept:, options: { namespace: } }
	end

	# return holiday title
	def title(show: nil, copy: nil, print: nil)
		prefix = title_action_prefix(show:, copy:)
		name.present? && print ?
			"#{prefix}#{kind_label}: #{name}" :
			"#{prefix}#{kind_label}"
	end

	# string view of object
	def to_s(style: nil)
		res  = self.kind_label
		res +=  "- #{self.name}"
		res += " (#{self.date_string})" if style == "notice"
		res
	end

	private
		# base: no-op; subclasses schedule
		def apply_schedule(date)
			proposal = Calendar::Schedule.new(club:, team:).propose(date, kind: :holiday)
			proposal&.apply_to(self)
		end

		# cleanup dependent teams, reassigning to 'dummy' category
		def unlink
			unless self.team_id # clean off copies
				season = Season.search_date(self.start_date)
				if season # we have a season for this event
					club.teams.for_season(season.id).each { |team| # delete event from all teams
						e_copy = Calendar::Event.holidays.where(team_id: team.id, name: self.name, start_time: self.start_time).first
						e_copy.delete if e_copy # delete linked event
					}
				end
			end
			super
		end
end
