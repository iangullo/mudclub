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

# app/components/calendar_component/week.rb
# ================================================
# CalendarComponent subclass to render weeks
# ================================================
class CalendarComponent::Week
	include Enumerable
	attr_reader :days

	delegate :each, :empty?, :size, to: :@days

	# Week receives events as :: Hash<Date, Array<Calendar::Event>>
	def initialize(dates:, events:, start_date:, create_url: nil, navigation: nil, owner: nil, rdx: nil)
		@days = build_days(create_url:, dates:, events:, navigation:, owner:, rdx:, start_date:)
	end

	private

		def build_days(create_url:, dates:, events:, navigation:, owner:, rdx:, start_date:)
			dates.map do |date|
				::CalendarComponent::Day.new(
					date:, start_date:, owner:, rdx:,
					create_url: create_url_for(create_url:, date:, navigation:),
					events:     events.fetch(date, [])
				)
			end
		end

		def create_url_for(create_url:, date:, navigation:)
			return unless create_url
			return if navigation && !navigation.allow_date?(date)

			create_url
		end
end
