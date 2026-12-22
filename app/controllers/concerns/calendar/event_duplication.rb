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

# app/controllers/concerns/calendar/event_duplication.rb
# ================================================
# Handle copying of MudClub events
# ================================================
module Calendar
	module EventDuplication
		extend ActiveSupport::Concern

		def copy
			@policy = check_policy!(Calendar::EventPolicy, record: @event)

			@season = Season.latest
			@teams  = get_teams
			if @teams
				@fields = create_fields(helpers.event_copy)
				@submit = create_submit
			else
				notice = helpers.flash_message("#{Team.val(:none)} ", "info")
				redirect_to event_path, notice:, data: { turbo_action: "replace" }
			end
		end

		private

			def get_teams
				teams = u_manager? ?
					u_club&.teams&.for_season(@season) || [] :
					current_user.team_list(season_id: @season.id)
				teams.map { |team| { id: team.id, name: team.name } }
			end

			def link_holidays
				return unless @event&.kind_holiday? && @event.team_id.to_i == 0

				season = Season.search_date(@event.start_date)
				return unless season

				@club.teams.for_season(season).each do |team|
					e_copy         = @event.dup
					e_copy.uuid    = nil
					e_copy.team_id = team.id
					e_copy.save
					team.events << e_copy
				end
			end

			def seek_duplicate_event(e_data)
				e_search            = @event.dup
				e_search.team_id    = e_data[:team_id].presence
				e_search.start_time = e_data[:start_date].presence
				e_search.hour       = e_data[:hour].presence
				e_search.min        = e_data[:min].presence
				e_copy              = Calendar::Event.where(start_time: e_search.start_time, team_id: e_search.team_id).first || e_search

				return if e_copy.id == @event.id

				e_copy.save unless e_copy.id
				e_copy.duration = @event.duration
				e_copy.targets.delete_all
				@event.targets.each { |target| e_copy.targets << target.dup }
				e_copy.tasks.delete_all
				@event.tasks.each { |task| e_copy.tasks << task.dup }
				@event = e_copy
			end
	end
end
