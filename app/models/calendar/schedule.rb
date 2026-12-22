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

# app/models/calendar/schedule.rb
# ================================================
# PORO Schedule abstraction to piece together scheduling functions
#      from Calendar ActiveRecord objects
# ================================================
class Calendar::Schedule
	attr_reader :club, :season, :team, :location, :person

	#-------------------------------------
	# Nested objects
	#-------------------------------------

	class AgendaEntry
		attr_reader :time, :kind, :object

		def initialize(time:, kind:, object:)
			@time   = time
			@kind   = kind
			@object = object
		end
	end

	class Proposal
		attr_reader :slot, :date, :duration, :location_id

		delegate :team, :location, :hour, :min, to: :slot, allow_nil: true

		def initialize(slot: nil, date: nil, start_time: nil, duration: nil, location_id: nil)
			@slot        = slot
			@date        = date
			@start_time  = start_time
			@duration    = duration    || slot&.duration
			@location_id = location_id || slot&.location_id
		end

		def apply_to(event)
			event.start_time  = start_time
			event.duration    = duration
			event.location_id = location_id
		end

		def start_time
			@start_time ||= date.to_datetime.change(hour: slot.hour, min: slot.min)
		end

		def end_time
			start_time + duration.minutes
		end
	end

	#-------------------------------------
	# Construction
	#-------------------------------------

	def initialize(club: nil, season: nil, team: nil, location: nil, person: nil)
		@team     = team
		@club     = club || team&.club
		@season   = season || team&.season
		@location = location
		@person   = person
	end

	#-------------------------------------
	# Event queries
	#-------------------------------------

	def events(from: nil, to: nil, kinds: nil)
		scope = Calendar::Event.chronological

		scope = scope.for_club(club)         if club
		scope = scope.for_season(season)     if season
		scope = scope.for_team(team)         if team
		scope = scope.for_location(location) if location

		scope = scope.where(start_time: from..) if from
		scope = scope.where(start_time: ..to)   if to
		scope = scope.where(kind: kinds)        if kinds

		scope
	end

	def today(kinds: nil)
		events(
			from: Date.current.beginning_of_day,
			to:   Date.current.end_of_day,
			kinds:
		)
	end

	def upcoming(kinds: nil) = events(from: Time.current, kinds:).first
	def last7(kinds: nil)    = events(from: 7.days.ago, kinds:)
	def last30(kinds: nil)   = events(from: 30.days.ago, kinds:)

	#-------------------------------------
	# Agenda
	#-------------------------------------

	def agenda
		events.map do |event|
			AgendaEntry.new(
				time: event.start_time,
				kind: :event,
				object: event
			)
		end.sort_by(&:time)
	end

	#-------------------------------------
	# Slot queries
	#-------------------------------------

	def slots
		scope = Calendar::Slot.order(:start)

		scope = scope.for_team(team)         if team
		scope = scope.for_season(season)     if season
		scope = scope.for_location(location) if location

		scope
	end

	#-------------------------------------
	# Occurrences
	#-------------------------------------

	def occurrences(from:)
		slots
			.map { |slot| slot.next_occurrence(from) }
			.sort_by(&:start_time)
	end

	def occurrences_on(date)
		slots
			.select { |slot| slot.occurs_on?(date) }
			.map { |slot| slot.occurrence(date) }
			.sort_by(&:start_time)
	end

	#-------------------------------------
	# Availability
	#-------------------------------------

	def available?(proposal, except: nil)
		overlaps(
			start_time: proposal.start_time,
			end_time: proposal.end_time,
			except:
		).empty?
	end

	def overlaps(start_time:, end_time:, except: nil)
		scope = events
		scope = scope.where.not(id: except.id) if except

		scope.where(
			"start_time < :end_time
       AND end_time > :start_time",
			start_time:,
			end_time:
		)
	end

	#-------------------------------------
	# Scheduling
	#-------------------------------------

	def propose(date = Date.current, kind: :session)
		case kind.to_sym
		when :match   then propose_match(date)
		when :session then propose_session(date)
		when :holiday then propose_holiday(date)
		end
	end

	# Future
	def generate(from:, to:)
		# recurrent session generation
	end

	#-------------------------------------
	# Export
	#-------------------------------------

	def export(name:, host:, kinds: nil)
		Calendar::ICalendar.new(events(kinds:), name:, host:).to_ics
	end

	private
		def propose_holiday(date)
			Proposal.new(
				start_time:  date.to_datetime.beginning_of_day,
				duration:    1440, # 24 hours (or 0 if holidays are zero-duration)
				location_id: 0
			)
		end

		def propose_match(date)
			return nil unless team

			last       = events(kinds: :match).last
			start_time = last ?
				last.start_time + 7.days :
				(date + 16.hours).to_datetime

			proposal = Proposal.new(
									start_time:,
									duration: 120,
									location_id: team.homecourt_id
								)

			until available?(proposal)
				start_time += 7.days
				proposal    = Proposal.new(start_time:, duration: 120, location_id: team.homecourt_id)
			end

			proposal
		end

		def propose_session(date)
			return nil unless team

			# 1. Try every slot that occurs on this date.
			same_day =
				team.slots
						.select { |slot| slot.occurs_on?(date) }
						.map    { |slot| slot.proposal_on(date) }

			same_day.each do |proposal|
				return proposal if available?(proposal)
			end

			# 2. Search forward.
			future =
				team.slots
						.map { |slot| slot.next_proposal(date) }
						.sort_by(&:start_time)

			future.each do |proposal|
				return proposal if available?(proposal)
			end

			nil
		end
end
