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

# app/models/calendar/event.rb
# ================================================
# Base Event objects - unspecialised
# ================================================
class Calendar::Event < ApplicationRecord
	localized_as "calendar.event"
	self.table_name = "events"

	after_initialize :set_changed_flag
	before_destroy :unlink

	#-------------------------------------
	# Data accessors
	#-------------------------------------
	attr_accessor :event_changed

	#-------------------------------------
	# Object relationships
	#-------------------------------------
	self.inheritance_column = "not_sti"
	belongs_to :club
	belongs_to :team, optional: true
	belongs_to :location, optional: true

	has_many :event_targets, class_name: "Calendar::EventTarget", dependent: :destroy
	has_many :targets, through: :event_targets
	has_many :tasks, -> { order(order: :asc).includes(:drill).with_rich_text_remarks }, class_name: "Training::Task", dependent: :destroy
	has_many :stats, dependent: :destroy
	has_many :attendances, class_name: "Calendar::Attendance", dependent: :destroy

	# DEPRECATED — do not USE; kept only for migration support
	# Will be removed in v2.1
	has_and_belongs_to_many :players

	accepts_nested_attributes_for :targets, reject_if: :all_blank, allow_destroy: true
	accepts_nested_attributes_for :event_targets, reject_if: :all_blank, allow_destroy: true
	accepts_nested_attributes_for :tasks, reject_if: :all_blank, allow_destroy: true
	accepts_nested_attributes_for :stats, reject_if: :all_blank, allow_destroy: true

	#-------------------------------------
	# Data validations
	#-------------------------------------
	validate :team_in_same_club

	#-------------------------------------
	# Included Modules
	#-------------------------------------
	include DomainEntity
	include Kinded
	include ShortenedModelName

	#-------------------------------------
	# ActiveRecord scopes
	#-------------------------------------
	pg_search_scope :search_by_name,
									against: :name,
									ignoring: :accents,
									using: { tsearch: { prefix: true } }

	scope :chronological, -> { order(:start_time) }
	scope :between,       ->(from, to) { where(start_time: from..to) }
	scope :for_club,      ->(club) { filter_by_id(:club_id, club).chronological }
	scope :for_location,  ->(location) { filter_by_id(:location_id, location) }
	scope :for_team,      ->(team) { filter_by_id(:team_id, team).chronological }
	scope :for_season,    ->(season) { between(season.start_date, season.end_date) }
	scope :club_events,   -> { where(team_id: nil) }
	scope :team_events,   -> { where.not(team_id: nil) }
	scope :past,          -> { where("start_time < ?", Time.current) }
	scope :upcoming,      -> { where("start_time > ?", Time.current) }
	scope :last7,         -> { between(Date.today - 7, Date.today + 1) }
	scope :last30,        -> { between(Date.today - 30, Date.today + 1) }
	scope :this_week,     -> { between(Time.current.at_beginning_of_week, Time.current.at_end_of_week) }
	scope :this_month,    -> { between(Time.current.at_beginning_of_month, Time.current.at_end_of_month) }
	scope :this_season,   -> { where("end_time < ?", Time.current) }
	scope :short_term,    -> { between(Time.current - 1.day.to_i, Time.current + 1.week.to_i) }
	scope :for_season,    ->(season) { between(season.start_date, season.end_date) }
	scope :normal,        -> { where("kind > 0") }
	scope :matches,       -> { where(kind: :match) }
	scope :sessions,      -> { where(kind: :session) }
	scope :holidays,      -> { where(kind: :holiday) }
	scope :non_training,  -> { where("kind=2 or (kind=0 and (team_id IS NULL OR team_id = 0))") }

	#-------------------------------------
	# Access to specialised domain variants
	#-------------------------------------

	def generic
		return self if instance_of?(Calendar::Event)
		becomes(Calendar::Event)
	end

	def kind_entry
		@kind_entry ||= kind_catalog.resolve(kind)
	end

	# Return specific presenter extension for this kind of Event
	def specific
		return self unless instance_of?(Calendar::Event)
		klass = self.class.specialization_for(kind)
		(klass && klass < Calendar::Event) ? becomes(klass) : self
	end

	def self.specialization_for(kind)
	  Calendar::Catalog::EventKinds.resolve(kind).specialization&.safe_constantize
	end

	#-------------------------------------
	# Event model Generic API
	#-------------------------------------

	# Attendees are always Assignments (team-level or club-level). Only
	# assignments whose Attendance row for this event # has status :present are
	# returned. This is the intentional contract for outings/stats editing:
	# coaches mark attendance first, then enter data.
	def attendees(kind = nil)
		scope = attendances.present
		scope = scope.for_membership_kind(kind) if kind
		Assignment.where(id: scope.select(:assignment_id)).by_number
	end

	# returns list of attendee ids
	def attendee_ids(kind = nil) = attendees(kind).pluck(:id)

	def attendee_url(assignment, cal: nil, rdx: nil)
		url = "/clubs/#{club&.id}"
		url += "/teams/#{team.id}" if team
		url += "/assignments/#{assignment.id}?event_id=#{self.id}"
		url += "&cal=#{cal}" if cal
		url += "&rdx=#{rdx}" if rdx
		url
	end

	# convenience accessors
	def athletes               = attendees(:athlete)
	def athlete_assignment_ids = attendee_ids(:athlete)
	def coaches                = attendees(:coach)
	def coach_assignment_ids   = attendee_ids(:coach)

	def date_string
		cad = self.start_time.year.to_s
		cad = cad + "/" + two_dig(self.start_date.month)
		cad = cad + "/" + two_dig(self.start_date.day)
	end

	# show this event?
	def display?
		return true if team.present?
		!kind_session?    # club events show; a teamless session is data error
	end

	def duration
		return 0 unless start_time && end_time

		((end_time - start_time) / 60).to_i
	end

	def duration=(minutes)
		return if start_time.blank?

		self.end_time = start_time + minutes.to_i.minutes
	end

	# Checks if a person has an attendance record for this event.
	# Only makes sense for team events; for club events, returns false.
	def has_athlete?(person, status: :present)
		return false unless team.present?

		scope = attendances
							.joins(assignment: :membership)
							.merge(Assignment.of_membership_kind(:athlete).for_team(team))
							.where(memberships: { person_id: person&.id })

		if status.is_a?(Array)
			scope = scope.where(attendances: { status: status })
		elsif status.present?
			scope = scope.where(attendances: { status: status })
		end

		scope.exists?
	end

	def hour = start_time&.hour || 18

	def hour=(newhour)
		self.start_time = self.start_time.change({ hour: newhour })
	end

	def min = start_time&.min  || 0

	def min=(newmin)
		self.start_time = self.start_time.change({ min: newmin })
	end

	# check if event (or associations) has changed
	def modified?
		res = self.changed? || @event_changed
		unless res
			res = self.stats.any?(&:saved_changes?)
			unless res
				res = self.event_targets.any?(&:saved_changes?)
				unless res
					res = self.tasks.any?(&:saved_changes?)
				end
			end
		end
		res
	end

	def plan(date = Date.current)
		proposal = Calendar::Schedule.new(team:).propose(date)

		if proposal
			proposal.apply_to(self)
		else
			self.start_time  = date.change(hour: 16)
			self.duration    = 60
			self.location_id = 0
		end

		self
	end

	# prepare default values for an event
	def prepare_defaults(start_date: nil)
		self.name  = self.kind_label
		date = start_date.present? ? start_date.to_date : Date.current
		apply_schedule(date)
	end

	def presenter
		@presenter ||= begin
			spec = specific
			spec.equal?(self) ?
				Presenter.new(self) :
				spec.presenter
		end
	end

	# rebuild Event using raw hash from a form submittal
	def rebuild(f_data, s_data = nil)
		spec = specific
		spec.equal?(self) ?
			apply_rebuild(f_data, s_data) :
			spec.rebuild(f_data, s_data)
	end

	def start_date = self.start_time&.to_date

	def time_string(t_end = true)
		timeslot_string(t_begin: self.start_time, t_end: ((self.kind_session? && t_end) ? self.end_time : nil))
	end

	#-------------------------------------
	# Event presentation helpers
	#-------------------------------------

	def row_summary
		[ [ to_s, 4 ] ]
	end

	# string with duration and minutes indication (')
	def s_dur = self.duration.to_s + "\'"

	# return name of assocatied symbol
	def symbol = { concept: "calendar" }

	# event title string
	def title(show: nil, copy: nil, print: nil)
		"#{title_action_prefix(show:, copy:)}#{kind_label}"
	end

	def title_action_prefix(show: nil, copy: nil)
		return "" if show
		return "#{UI::Action.act(:copy)} " if copy && id
		return "#{UI::Action.act(:edit)} " if id
		"#{UI::Action.act(:create)}"
	end

	# string view of object
	def to_s(style: nil)
		res  = self.kind_label
		res += " (#{self.date_string})" if style == "notice"
		res
	end

	#-------------------------------------
	# Class methods
	#-------------------------------------

	# Find a slot matching slot form data
	def self.next(s_data)
		unless s_data.empty?
			t = Time.new(2021, 8, 30, s_data[:hour].to_i + 1, s_data[:min].to_i)
			Calendar::Slot.where(
				wday: s_data[:wday].to_i, start: t, team_id: s_data[:team_id].to_i
			).or(
				Calendar::Slot.where(
					wday: s_data[:wday].to_i, start: t, location_id: s_data[:location_id].to_i
				)
			).first
		else
			nil
		end
	end

	# prepare a new Event using data provided
	def self.prepare(data)
		team = Team.find_by(id: data[:team_id])
		club = team&.club || Club.find_by(id: data[:club_id])

		return nil unless club
		return nil if team && team.club != club

		event = new(club:, team:, kind: data[:kind]&.to_sym).specific
		event.prepare_defaults(start_date: data[:start_date])

		event
	end

	# Search for a list of Events
	# s_data is an array with either club_id+season_id+kind+name or team_id+kind+name
	def self.search(params = {})
		events =
			if params[:team_id].present?
				team = Team.find_by(id: params[:team_id])
				return none unless team
				for_team(team)
			elsif params[:club_id].present?
				club = Club.find_by(id: params[:club_id])
				return none unless club
				for_club(club)
			else
				upcoming
			end

		if params[:season_id].present?
			season = Season.find_by(id: params[:season_id])
			events = events.for_season(season) if season
		end

		events = events.of_kind(params[:kind]) if params[:kind].present?
		events = events.search_by_name(params[:name]) if params[:name].present?

		events.chronological
	end

	private

		# parse form data to get it pushed into the event attributes & stats
		def apply_rebuild(f_data, s_data)
			self.start_time  = f_data[:start_date]       if f_data[:start_date].present?
			self.hour        = f_data[:hour].to_i        if f_data[:hour].present?
			self.min         = f_data[:min].to_i         if f_data[:min].present?
			self.duration    = f_data[:duration].to_i    if f_data[:duration].present?
			self.name        = f_data[:name]             if f_data[:name].present?
			self.location_id = f_data[:location_id].to_i if f_data[:location_id].present?
			self.home        = f_data[:home]             if f_data[:home].present?

			# manage stats if provided
			if s_data && team
					Stat::Writer.new(team.sport).update_stats(event_id: id, stats_data: s_data)
			end

			rebuild_extras(f_data, s_data)
		end

		# base: no-op; subclasses schedule
		def apply_schedule(date)
		end

		# no-op base — subclasses override only when their kind has extra
		# rebuild concerns (currently: Training::Session's targets & tasks)
		def rebuild_extras(_f_data, _s_data)
		end

		def set_changed_flag
			@event_changed = false
		end

		# Cleanup related actions - probably needs changing to just remove the url
		def unlink
			UserAction.prune("/events/#{self.id}")
		end

		def team_in_same_club
			return if team.blank?
			return if team.club_id == club_id

			errors.add(:team, :invalid)
		end
end
