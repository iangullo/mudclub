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

# app/controllers/concerns/calendar/event_attendance.rb
# ================================================
# Handle attendances for MudClub events
# ================================================
module Calendar
	module EventAttendance
		extend ActiveSupport::Concern

		def attendance
			@policy = check_policy!(Calendar::EventPolicy, record: @event)

			@header = create_fields(helpers.event_attendance_header)
			@fields = create_fields(helpers.event_attendance_form)
			@submit = create_submit(retlnk: event_path)
		end

		private

			def check_attendance(athlete_assignment_ids)
				team = @event.team
				return false unless team

				valid_ids = Assignment
					.of_membership_kind(:athlete)
					.where(team: team)
					.where(id: Array(athlete_assignment_ids).compact)
					.where("starts_on <= ?", @event.start_date)
					.where("ends_on IS NULL OR ends_on >= ?", @event.start_date)
					.pluck(:id)
					.to_set

				changed = false

				valid_ids.each do |aid|
					att = @event.attendances.find_or_initialize_by(assignment_id: aid)
					next if att.present?

					att.update!(status: :present)
					changed = true
				end

				@event.attendances.each do |att|
					next if valid_ids.include?(att.assignment_id) || att.absent?

					att.update!(status: :absent)
					changed = true
				end

				changed
			end
	end
end
