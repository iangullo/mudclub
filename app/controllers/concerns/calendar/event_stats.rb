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

# app/controllers/concerns/calendar/event_stats.rb
# ================================================
# Handle stats for MudClub events - typically matches
# ================================================
module Calendar
	module EventStats
		extend ActiveSupport::Concern

		included do
			before_action :set_athlete, only: %i[ athlete_stats edit_athlete_stats ]
		end

		def athlete_stats
			@policy = check_policy!(Calendar::EventPolicy, record: @event, person: @athlete&.person)

			if @assignment && @event.has_athlete?(@athlete&.person)
				@header = create_fields(helpers.event_header(cols: @event.presenter.show_cols))
				@fields = create_fields(helpers.event_athlete_stats)
				@submit = create_submit(submit: path_for(@event.generic, action: :edit_athlete_stats, athlete_id: @athlete.id), frame: :modal)
			else
				redirect_to path_for(@team), data: { turbo_action: "replace" }
			end
		end

		def edit_athlete_stats
			@policy = check_policy!(Calendar::EventPolicy, record: @event, person: @athlete&.person)

			if @event.has_athlete?(@athlete&.person)
				@header = create_fields(helpers.event_header(cols: @event.kind_session? ? 3 : nil))
				@fields = create_fields(helpers.event_edit_athlete_stats)
				@submit = create_submit
			else
				redirect_to path_for(@team), data: { turbo_action: "replace" }
			end
		end

		private

			def check_stats(stats)
				return false unless stats.respond_to?(:each_pair)

				stats_hash = stats.respond_to?(:to_unsafe_h) ? stats.to_unsafe_h : stats.to_h
				@sport.parse_stats(@event, stats_hash)
				@sport.update_stats(event_id: @event.id, stats_data: stats_hash)
				true
			end

			def find_active_athlete(person_id, team, date)
				Assignment.joins(:membership)
					.where(memberships: { person_id: person_id, club_id: team.club_id, kind: :athlete })
					.where(team: team)
					.where("starts_on <= ?", date)
					.where("ends_on IS NULL OR ends_on >= ?", date)
					.first
			end

			def set_athlete
				@athlete = Assignment.find_by(id: get_param(:athlete_id))
			end
	end
end
