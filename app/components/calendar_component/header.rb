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

# app/components/calendar_component/header.rb
# ================================================
# CalendarComponent subclass to render component header
# ================================================
class CalendarComponent::Header
	attr_reader :title, :back_button, :next_button, :navigator, :weekdays

	def initialize(start_date:, navigation:, anchor:, rdx:)
		@start_date  = start_date
		@navigation  = navigation
		@anchor      = anchor
		@rdx         = rdx

		@back_button = build_adj_button(:back,    adjacent_month(:prev))
		@navigator   = build_navigator
		@next_button = build_adj_button(:forward, adjacent_month(:next))
		@title       = title_for(start_date)
		@weekdays    = weekday_names
	end

	private
		def adjacent_month(direction)
			if @navigation
				return unless @navigation.public_send("#{direction}?")
				return @navigation.public_send("#{direction}_month")
			end

			@start_date.public_send("#{direction}_month")
		end

		def build_adj_button(kind, month)
			return unless month

			ButtonComponent.new(kind:, label: "", url: month_url(month))
		end

		# prepare dropdown for month selector
		def build_navigator
			return nil unless @navigation&.bounded?

			DropdownComponent.new(
				kind: :link, name: :month_selector,
				label: title, options: month_options
			)
		end

		def month_options
			@navigation.destinations.map do |date|
				{
					label:  title_for(date),
					url:    month_url(date),
					active: date == @start_date
				}
			end
		end

		# url for_date on top of the @anchor
		def month_url(for_date)
			date = for_date.beginning_of_month
			res  = "#{@anchor.split('?').first}?start_date=#{date}"
			res += "&rdx=#{@rdx}" if @rdx
			res
		end

		def title_for(date)
			"#{Calendar::I18n.val(:monthnames)[date.month]} #{date.year}"
		end

		def weekday_names = Calendar::I18n.val(:daynames_short)[1..7].freeze
end
