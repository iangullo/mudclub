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

# app/components/calendar_component/day.rb
# ================================================
# CalendarComponent subclass to render empty days
# ================================================
class CalendarComponent::Day
	DAY_CLASSES = {
		current: "bg-gray-100 text-gray-500 text-center",
		other:   "bg-gray-500 text-gray-100 text-center"
	}.freeze

	attr_reader :date, :events, :create_button

	def initialize(date:, events:, start_date:, create_url: nil, owner: nil, rdx: nil)
		@start_date = start_date
		@date       = date
		@events     = build_events(events, rdx:)

		if empty? && create_url
			@create_button = new_event_button(date, owner:, create_url:, rdx:)
		end
	end

	def css
		DAY_CLASSES[current? ? :current : :other]
	end

	def current? = date.month == @start_date.month
	def day      = date.day
	def empty?   = events.empty?

	private

		def build_events(events, rdx:)
			events.map do |event|
				CalendarComponent::EventButton.new(event, rdx:)
			end
		end

		def cal_new_opts(kind, c_url)
			{
				label: Calendar::Catalog::EventKinds.label(kind),
				url:   "#{c_url}&event[kind]=#{kind}",
				data:  { turbo_frame: :modal }
			}
		end

		# dropdown button definition to create a new Event
		def new_event_button(date, owner:, create_url:, rdx:)
			c_url  = "#{create_url}?event[start_date]=#{date}&event[cal]=true"
			c_url += "&event[rdx]=#{rdx}" if rdx
			cname  = "add_btn_#{date.strftime('%Y%m%d')}"
			b_hash = { kind: :add, name: cname }
			case owner
			when Club	# new Club holiday
				b_url = "#{c_url}&event[kind]=holiday&event[team_id]=0"
				ButtonComponent.new(**b_hash.merge(url: b_url, frame: :modal))
			when Team # new team event
				button = b_hash.merge({ options: [] })
				button[:options] << cal_new_opts(:session, c_url)
				button[:options] << cal_new_opts(:match,   c_url)
				button[:options] << cal_new_opts(:holiday, c_url)
				DropdownComponent.new(button)
			else
				nil
			end
		end
end
