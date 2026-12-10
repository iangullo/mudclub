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
# app/models/calendar/schedule.rb
#
# PORO Schedule abstraction to piece together scheduling functions
#      from Calendar ActiveRecord objects
# ================================================
class Calendar::Schedule
	class AgendaEntry
		attr_reader :time, :kind, :object

		def initialize(time:, kind:, object:)
			@time   = time
			@kind   = kind
			@object = object
		end
	end

	# General Scheduling access methods
	class << self
		# ----------------------------------------------
		# Agenda
		# ----------------------------------------------
		def agenda(season: nil, club: nil, team: nil, person: nil)
			entries = []

			events(season:, club:, team:, person:).each do |event|
				entries << AgendaEntry.new(
					time: event.start_time,
					kind: :event,
					object: event
				)
			end

			entries.sort_by!(&:time)
		end

		# ----------------------------------------------
		# Seasons
		# ----------------------------------------------

		# return current season
		def current_season
			season(Date.current)
		end

		# show latest (chronologically) season
		def latest_season
			Season.latest
		end

		# return season for a specific date
		def season(date)
			Season.search_date(date)
		end

		# ----------------------------------------------
		# Events
		# ----------------------------------------------

		# return filtered events collection
		def events(club: nil, season: nil, team: nil, person: nil, location: nil, from: nil, to: nil, kinds: nil)
			club ||= team&.club
			scope = Calendar::Event.chronological
			scope = scope.for_club(club)            if club
			scope = scope.for_season(season)        if season
			scope = scope.for_team(team)            if team
			scope = scope.for_location(location)    if location
			scope = scope.where(start_time: from..) if from
			scope = scope.where(start_time: ..to)   if to
			scope = scope.where(kind: kinds)        if kinds

			scope
		end

		# return upcoming filtered events
		def upcoming(**opts)
			opts[:from] = Time.current
			events(**opts).first
		end

		# return filtered events for today
		def today(**opts)
			opts[:from] = Date.current.beginning_of_day
			opts[:to]   = Date.current.end_of_day
			events(**opts)
		end

		# return filtered events for past week
		def last7(**opts)
			opts[:from] = 7.days.ago
			events(**opts)
		end

		# return filtered events for past month
		def last30(**opts)
			opts[:from] = 30.days.ago
			events(**opts)
		end

		# ----------------------------------------------
		# Slots
		# ----------------------------------------------

		# return filtered time slots
		def slots(season: nil, team: nil, location: nil, weekday: nil)
			scope = Calendar::Slot.all
			scope = scope.for_season(season)     if season
			scope = scope.for_team(team)         if team
			scope = scope.for_location(location) if location
			scope = scope.for_wday(weekday)      if weekday
			scope.order(:start)
		end

		# is this slot available?
		def available?(...)
			overlaps(...).empty?
		end

		# is this slot overlapping with another one?
		def overlaps(start_time:, end_time:, location: nil, team: nil, except: nil)
			scope = events(location:, team:)
			scope = scope.where.not(id: except.id) if except

			scope = scope.where(
				"start_time < :end_time AND end_time > :start_time",
				start_time:, end_time:
			)

			scope.chronological
		end

		# ----------------------------------------------
		# Exporting
		# ----------------------------------------------

		# Export calendar event (or full calendar?)
		def export(name:, host:, season: nil, team: nil, location: nil, person: nil, kinds: nil)
			opts = { season:, team:, location:, person:, kinds: }
			Calendar::ICalendar.new(events(**opts), name: name, host: host).to_ics
		end
	end
end
