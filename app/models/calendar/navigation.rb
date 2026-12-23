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
# PORO to simplify calendar nagivation hooks
# ================================================
class Calendar::Navigation
	attr_reader :start_date, :first_date, :last_date

	def initialize(start_date:, first_date: nil, last_date: nil)
		@start_date = start_date.beginning_of_month
		@first_date = first_date
		@last_date  = last_date
	end

	def allow_date?(date)
		return false if @first_date && date < @first_date
		return false if @last_date  && date > @last_date
		true
	end

	def next_month = start_date.next_month

	def next?
		last_date.nil? || next_month <= last_date.beginning_of_month
	end

	def previous_month = start_date.prev_month

	def previous?
		first_date.nil? || previous_month >= first_date.beginning_of_month
	end
end
