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
# frozen_string_literal: true

# app/components/calendar_component/event_button.rb
# ================================================
# CalendarComponent subclass to render events
# ================================================
class CalendarComponent::EventButton
	attr_reader :button

	def initialize(event, rdx:)
		@event  = event.specific
		@rdx    = rdx
		@button = ButtonComponent.new(**build_button)
	end

	delegate_missing_to :@event

	def to_s = @event.to_s

	private
		# common builder for event  button hashes
		def button_hash(color:, tooltip:, frame: "_top")
			{
				kind: :calendar_event, color:, frame:, rdx: @rdx,
				symbol: event_symbol, tooltip:,
				url:    event_path
			}
		end

		# Dispatch to the canonical builder for this event kind.
		def build_button
			send("#{kind}_button")
		end

		def holiday_button
		  button_hash(
				color:   :gray,
				frame:   :modal,
				tooltip: { rows: [ [ to_s ] ] }
			)
		end

		def match_button
			match = specific
			score = match.total_score	# our team first

			button_hash(
				color:   match_color(score),
				tooltip: { rows: match_score(match:, score:) }
			)
		end

		def session_button
			button_hash(
				color: :blue,
				tooltip: {
					rows: [
						[ to_s ],
						[ time_string(true) ]
					]
				}
			)
		end

		def match_color(score)
			if score[:ours][:points] > score[:opps][:points]
				:green
			elsif score[:ours][:points] < score[:opps][:points]
				:red
			else
				:yellow
			end
		end

		def match_score(match:, score:)
			home  = match.home? ? score[:ours] : score[:opps]
			away  = match.home? ? score[:opps] : score[:ours]
			[
				[ home[:team], home[:points] ],
				[ away[:team], away[:points] ]
			]
		end

		# polymorphic event path route calculator
		def event_path
			lnk  = "/clubs/#{club_id}"
			lnk += "/teams/#{team_id}" if team_id
			lnk += "/events/#{id}?cal=true"
			lnk += "&rdx=#{@rdx}" if @rdx
			lnk
		end

		# place correct symbol on the event
		def event_symbol
			{
				concept: @event.kind,
				options: {
					size: "30x30",
					namespace: team&.sport&.name || "sport"
				}
			}
		end
end
