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

# app/models/calendar/navigation.rb
# ================================================
# PORO to simplify Calendar navigation UX
# ================================================
class Calendar::Navigation
	attr_reader :start_date, :first_date, :last_date

	def initialize(start_date:, first_date: nil, last_date: nil)
		@start_date = start_date.beginning_of_month
		@first_date = first_date
		@last_date  = last_date
	end

	#-------------------------------------
	# Common API
	#-------------------------------------
	def allow_date?(date)
		return false if @first_date && date < @first_date
		return false if @last_date  && date > @last_date
		true
	end

	# Navigation scope
	def bounded? = first_month.present? && last_month.present?

	def destinations
		return [] unless bounded?
		years.flat_map { |year| months(year) }
	end

	def next?
		last_date.nil? || next_month <= last_date.beginning_of_month
	end

	def prev?
		first_date.nil? || prev_month >= first_date.beginning_of_month
	end

	#-------------------------------------
	# month retrieval shortcuts
	#-------------------------------------
	def first_month = first_date&.beginning_of_month
	def last_month  = last_date&.beginning_of_month
	def next_month  = start_date.next_month
	def prev_month  = start_date.prev_month

	def months(year = start_date.year)
		year = year.year if year.is_a?(Date)

		first = Date.new(year, 1, 1)
		last  = Date.new(year, 12, 1)

		first = [ first, first_month ].max if first_month
		last  = [ last, last_month ].min if last_month

		return [] if first > last

		(first.month..last.month).map do |month|
			Date.new(year, month, 1)
		end
	end

	#-------------------------------------
	# Year accessor
	#-------------------------------------
	def years
		return [] unless bounded?

		(first_month.year..last_month.year).map do |year|
			Date.new(year, 1, 1)
		end
	end
end
