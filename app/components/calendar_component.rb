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

# app/components/calendar_component.rb
# ================================================
# CalendarComponent - manage a calendar view as ViewComponent using TailwindCSS
# ================================================
# Each calendar is defined by:
#   => start_date: (expected to be the first day of a month)
#		=> events: list of events to be rendered. With each event object having:
#			=> start_time, end_time and kind
# optional: associated form object (if needed)
# ================================================
class CalendarComponent < ApplicationComponent
	# start calendar
	def initialize(anchor: {}, owner: nil, start_date:, create_url: nil, events: nil)
		@start_date = start_date || Date.current
		anchor_url  = anchor[:url].presence
		rdx         = anchor[:rdx].presence
		navigation  = owner&.calendar_navigation(start_date:)
		cal_events  = events_by_date(events || owner&.events || [])

		@header = build_header(anchor: anchor_url, navigation:, rdx:)
		@weeks  = build_weeks(owner:, create_url:, events: cal_events, navigation:, rdx:)
	end

	private
		def build_header(anchor:, navigation:, rdx:)
			CalendarComponent::Header.new(
				anchor:, navigation:, rdx:,
				start_date: @start_date,
			)
		end

		def build_weeks(owner:, create_url:, events:, navigation:, rdx:)
			month.each_slice(7).to_a.map do |dates|
				Week.new(
					start_date: @start_date,
					create_url:, dates:, events:, navigation:, owner:, rdx:
				)
			end
		end

		def calendar_first_day
			first = @start_date.beginning_of_month

			first.wday == 1 ?
				first :
				first.prev_occurring(:monday)
		end

		def calendar_last_day
			last = @start_date.end_of_month

			last.wday == 0 ?
				last :
				last.next_occurring(:sunday)
		end

		def month
			calendar_first_day..calendar_last_day
		end

		def events_by_date(events)
			events.group_by { |event| event.start_date.to_date }
		end
end
