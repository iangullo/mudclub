require "test_helper"

class Calendar::ScheduleTest < ActiveSupport::TestCase
	setup do
		@club     = clubs(:mudclub)
		@season   = seasons(:current)
		@team     = teams(:senior_a)
		@location = locations(:home_court)

		# Freeze mid-year inside seasons(:current) and create deterministic events
		# so tests never break when fixtures roll over the calendar year in December.
		travel_to Time.zone.local(Date.current.year, 6, 15, 10, 0, 0)

		@train_event = Calendar::Event.create!(
			name: "Senior A Training session",
			kind: :session,
			club: @club,
			team: @team,
			location: @location,
			start_time: 1.week.from_now.beginning_of_hour,
			end_time:   1.week.from_now.beginning_of_hour + 1.hour
		)

		@match_event = Calendar::Event.create!(
			name: "Senior A vs Rivals",
			kind: :match,
			club: @club,
			team: @team,
			location: @location,
			start_time: 2.weeks.from_now.beginning_of_hour,
			end_time:   2.weeks.from_now.beginning_of_hour + 2.hours
		)

		@rest_event = Calendar::Event.create!(
			name: "Senior A Rest Day",
			kind: :rest,
			club: @club,
			team: @team,
			location: locations(:indoor_gym),
			start_time: 3.weeks.from_now.beginning_of_hour,
			end_time:   3.weeks.from_now.beginning_of_hour + 8.hours
		)
	end

	teardown do
		travel_back
	end

	# ============================================================================
	# Initialization & Attribute Inference
	# ============================================================================

	test "initializes with explicit attributes" do
		person = Object.new
		schedule = Calendar::Schedule.new(
			club: @club,
			season: @season,
			team: @team,
			location: @location,
			person: person
		)

		assert_equal @club, schedule.club
		assert_equal @season, schedule.season
		assert_equal @team, schedule.team
		assert_equal @location, schedule.location
		assert_equal person, schedule.person
	end

	test "infers club and season from team when omitted" do
		schedule = Calendar::Schedule.new(team: @team)

		assert_equal @team.club, schedule.club
		assert_equal @team.season, schedule.season
	end

	test "explicit club and season override team defaults" do
		other_club   = clubs(:south)
		other_season = seasons(:previous)

		schedule = Calendar::Schedule.new(
			club: other_club,
			season: other_season,
			team: @team
		)

		assert_equal other_club, schedule.club
		assert_equal other_season, schedule.season
	end

	# ============================================================================
	# Nested Objects: AgendaEntry & Proposal
	# ============================================================================

	test "AgendaEntry stores time, kind, and object" do
		entry = Calendar::Schedule::AgendaEntry.new(
			time: @train_event.start_time,
			kind: :event,
			object: @train_event
		)

		assert_equal @train_event.start_time, entry.time
		assert_equal :event, entry.kind
		assert_equal @train_event, entry.object
	end

	test "Proposal calculates start_time, end_time, delegates attributes, and applies to event" do
		date = Date.new(Date.current.year, 6, 15)
		slot = Struct.new(:team, :location, :location_id, :duration, :hour, :min).new(
			@team, @location, @location.id, 90, 18, 30
		)

		proposal = Calendar::Schedule::Proposal.new(slot: slot, date: date)

		expected_start = date.to_datetime.change(hour: 18, min: 30)
		expected_end   = expected_start + 90.minutes

		assert_equal expected_start, proposal.start_time
		assert_equal expected_end, proposal.end_time
		assert_equal @team, proposal.team
		assert_equal @location, proposal.location
		assert_equal @location.id, proposal.location_id
		assert_equal 90, proposal.duration

		event = Calendar::Event.new
		proposal.apply_to(event)

		assert_equal expected_start, event.start_time
		assert_equal 90, event.duration
		assert_equal @location.id, event.location_id
	end

	test "Proposal initializes from explicit attributes without a slot" do
		start_time = Time.zone.local(Date.current.year, 7, 1, 16, 0)
		proposal   = Calendar::Schedule::Proposal.new(start_time:, duration: 120, location_id: @location.id)

		assert_equal start_time, proposal.start_time
		assert_equal start_time + 120.minutes, proposal.end_time
		assert_nil proposal.slot

		event = Calendar::Event.new
		proposal.apply_to(event)
		assert_equal start_time, event.start_time
		assert_equal 120, event.duration
		assert_equal @location.id, event.location_id
	end

	test "propose with kind: :match skips conflicting 7-day windows" do
		schedule = Calendar::Schedule.new(team: @team)
		# @match_event is at 2.weeks.from_now; block 3.weeks.from_now so it must pick 4.weeks.from_now
		blocked_start = @match_event.start_time + 7.days
		Calendar::Event.create!(
			name: "Court Occupied", kind: :session, club: @club, team: @team, location: @location,
			start_time: blocked_start, end_time: blocked_start + 2.hours
		)

		proposal = schedule.propose(Date.current, kind: :match)
		assert_equal @match_event.start_time + 14.days, proposal.start_time
		assert_equal 120, proposal.duration
		assert_equal @team.homecourt_id, proposal.location_id
	end

	test "propose with kind: :holiday returns a proposal even without a team" do
		target_date = Date.new(Date.current.year, 8, 15)
		schedule    = Calendar::Schedule.new(club: @club)
		proposal    = schedule.propose(target_date, kind: :holiday)

		assert_not_nil proposal
		assert_equal target_date.to_datetime.beginning_of_day, proposal.start_time
	end

	# ============================================================================
	# Event Queries & Time Helpers
	# ============================================================================

	test "events filters by club, season, team, location, date range, and kinds" do
		schedule = Calendar::Schedule.new(
			club: @club,
			season: @season,
			team: @team,
			location: @location
		)

		results = schedule.events(
			from: Time.current,
			to: 2.weeks.from_now + 1.day,
			kinds: [ :session, :match ]
		)

		assert_equal [ @train_event, @match_event ], results.to_a
		assert_not_includes results, @rest_event
	end

	test "events excludes events outside the inferred season" do
		out_of_season_event = Calendar::Event.create!(
			name: "Next Year Match",
			kind: :match,
			club: @club,
			team: @team,
			location: @location,
			start_time: @season.end_date.to_datetime + 5.days,
			end_time:   @season.end_date.to_datetime + 5.days + 2.hours
		)

		schedule = Calendar::Schedule.new(team: @team)

		assert_includes schedule.events, @train_event
		assert_not_includes schedule.events, out_of_season_event
	end

	test "events filters by single kind" do
		schedule = Calendar::Schedule.new(team: @team)
		results  = schedule.events(kinds: :match)

		assert_equal [ @match_event ], results.to_a
	end

	test "today returns only events occurring on Date.current" do
		today_event = Calendar::Event.create!(
			name: "Today Training",
			kind: :session,
			club: @club,
			team: @team,
			location: @location,
			start_time: Date.current.to_datetime.change(hour: 18, min: 0),
			end_time:   Date.current.to_datetime.change(hour: 19, min: 30)
		)

		schedule = Calendar::Schedule.new(team: @team)
		results  = schedule.today

		assert_includes results, today_event
		assert_not_includes results, @train_event
	end

	test "upcoming returns the first chronological event after Time.current" do
		schedule = Calendar::Schedule.new(team: @team)

		assert_equal @train_event, schedule.upcoming
		assert_equal @match_event, schedule.upcoming(kinds: :match)
	end

	test "last7 and last30 filter events starting from 7 and 30 days ago" do
		event_5_days_ago = Calendar::Event.create!(
			name: "5 days ago", kind: :session, club: @club, team: @team, location: @location,
			start_time: 5.days.ago, end_time: 5.days.ago + 1.hour
		)
		event_15_days_ago = Calendar::Event.create!(
			name: "15 days ago", kind: :session, club: @club, team: @team, location: @location,
			start_time: 15.days.ago, end_time: 15.days.ago + 1.hour
		)
		event_40_days_ago = Calendar::Event.create!(
			name: "40 days ago", kind: :session, club: @club, team: @team, location: @location,
			start_time: 40.days.ago, end_time: 40.days.ago + 1.hour
		)

		schedule = Calendar::Schedule.new(team: @team)

		assert_includes schedule.last7, event_5_days_ago
		assert_not_includes schedule.last7, event_15_days_ago

		assert_includes schedule.last30, event_5_days_ago
		assert_includes schedule.last30, event_15_days_ago
		assert_not_includes schedule.last30, event_40_days_ago
	end

	# ============================================================================
	# Agenda
	# ============================================================================

	test "agenda wraps events in AgendaEntry objects sorted chronologically" do
		schedule = Calendar::Schedule.new(team: @team)
		entries  = schedule.agenda

		assert_equal 3, entries.size
		assert entries.all? { |e| e.is_a?(Calendar::Schedule::AgendaEntry) }
		assert entries.all? { |e| e.kind == :event }
		assert_equal [ @train_event, @match_event, @rest_event ], entries.map(&:object)
		assert_equal entries.map(&:time).sort, entries.map(&:time)
	end

	# ============================================================================
	# Slot Queries & Occurrences
	# ============================================================================

	test "slots scopes Calendar::Slot by team, season, and location" do
		schedule = Calendar::Schedule.new(team: @team, season: @season, location: @location)
		slots    = schedule.slots

		assert_kind_of ActiveRecord::Relation, slots
		slots.each do |slot|
			assert_equal @team.id, slot.team_id
			assert_equal @season.id, slot.season_id
			assert_equal @location.id, slot.location_id
		end
	end

	test "occurrences returns next occurrences sorted by start_time" do
		ref_time = Time.current
		occ_late  = Struct.new(:start_time).new(ref_time + 3.days)
		occ_early = Struct.new(:start_time).new(ref_time + 1.day)

		slot_a = Object.new
		slot_a.define_singleton_method(:next_occurrence) { |_from| occ_late }

		slot_b = Object.new
		slot_b.define_singleton_method(:next_occurrence) { |_from| occ_early }

		schedule = Calendar::Schedule.new(team: @team)

		with_stub(schedule, :slots, [ slot_a, slot_b ]) do
			assert_equal [ occ_early, occ_late ], schedule.occurrences(from: ref_time)
		end
	end

	test "occurrences_on filters slots occurring on date and sorts by start_time" do
		target_date = Date.new(Date.current.year, 6, 15)
		occ_1900 = Struct.new(:start_time).new(target_date.to_datetime.change(hour: 19))
		occ_1700 = Struct.new(:start_time).new(target_date.to_datetime.change(hour: 17))

		slot_late = Object.new
		slot_late.define_singleton_method(:occurs_on?) { |d| d == target_date }
		slot_late.define_singleton_method(:occurrence) { |_d| occ_1900 }

		slot_early = Object.new
		slot_early.define_singleton_method(:occurs_on?) { |d| d == target_date }
		slot_early.define_singleton_method(:occurrence) { |_d| occ_1700 }

		slot_other_day = Object.new
		slot_other_day.define_singleton_method(:occurs_on?) { |_d| false }

		schedule = Calendar::Schedule.new(team: @team)
		with_stub(schedule, :slots, [ slot_late, slot_early, slot_other_day ]) do
			assert_equal [ occ_1700, occ_1900 ], schedule.occurrences_on(target_date)
		end
	end

	# ============================================================================
	# Availability & Overlap Detection
	# ============================================================================

	test "overlaps detects partial, enclosing, and enclosed intersections while allowing adjacent events" do
		s = @train_event.start_time
		e = @train_event.end_time
		schedule = Calendar::Schedule.new(location: @location)
		# 1. Adjacent before -> NO overlap
		assert_empty schedule.overlaps(start_time: s - 1.hour, end_time: s)
		# 2. Adjacent after -> NO overlap
		assert_empty schedule.overlaps(start_time: e, end_time: e + 1.hour)
		# 3. Partial overlap at start -> OVERLAP
		assert_includes schedule.overlaps(start_time: s - 30.minutes, end_time: s + 30.minutes), @train_event
		# 4. Partial overlap at end -> OVERLAP
		assert_includes schedule.overlaps(start_time: e - 30.minutes, end_time: e + 30.minutes), @train_event
		# 5. Completely enclosing -> OVERLAP
		assert_includes schedule.overlaps(start_time: s - 15.minutes, end_time: e + 15.minutes), @train_event
		# 6. Completely enclosed -> OVERLAP
		assert_includes schedule.overlaps(start_time: s + 10.minutes, end_time: e - 10.minutes), @train_event
		# 7. Except parameter ignores self when rescheduling
		assert_empty schedule.overlaps(start_time: s, end_time: e, except: @train_event)
	end

	test "available? returns true when clear and false when overlapping" do
		date = @train_event.start_time.to_date
		slot = Struct.new(:team, :location, :location_id, :duration, :hour, :min).new(
		@team, @location, @location.id, 60, @train_event.start_time.hour, @train_event.start_time.min
		)
		proposal = Calendar::Schedule::Proposal.new(slot: slot, date: date)
		schedule = Calendar::Schedule.new(location: @location)
		assert_not schedule.available?(proposal)
		assert schedule.available?(proposal, except: @train_event)
	end

	# ============================================================================
	# Scheduling / Propose
	# ============================================================================

	test "propose selects an available same-day slot first" do
		target_date = Date.new(Date.current.year, 7, 1)
		slot_def = Struct.new(:team, :location, :location_id, :duration, :hour, :min)
		blocked_slot = slot_def.new(@team, @location, @location.id, 60, 18, 0)
		free_slot    = slot_def.new(@team, @location, @location.id, 60, 20, 0)
		blocked_proposal = Calendar::Schedule::Proposal.new(slot: blocked_slot, date: target_date)
		free_proposal    = Calendar::Schedule::Proposal.new(slot: free_slot, date: target_date)
		Calendar::Event.create!(
			name: "Conflict", kind: :session, club: @club, team: @team, location: @location,
			start_time: blocked_proposal.start_time, end_time: blocked_proposal.end_time
		)
		[ blocked_slot, free_slot ].zip([ blocked_proposal, free_proposal ]).each do |s, prop|
			s.define_singleton_method(:occurs_on?) { |d| d == target_date }
			s.define_singleton_method(:proposal_on) { |_d| prop }
		end
		schedule = Calendar::Schedule.new(team: @team, location: @location)
		with_stub(@team, :slots, [ blocked_slot, free_slot ]) do
			assert_equal free_proposal, schedule.propose(target_date)
		end
	end
	test "propose searches forward chronologically when no same-day slots are available" do
		target_date = Date.new(Date.current.year, 7, 1)
		slot_def = Struct.new(:team, :location, :location_id, :duration, :hour, :min)
		slot_a = slot_def.new(@team, @location, @location.id, 60, 18, 0)
		slot_b = slot_def.new(@team, @location, @location.id, 60, 18, 0)
		prop_plus_3d = Calendar::Schedule::Proposal.new(slot: slot_a, date: target_date + 3.days)
		prop_plus_1d = Calendar::Schedule::Proposal.new(slot: slot_b, date: target_date + 1.day)
		slot_a.define_singleton_method(:occurs_on?) { |_d| false }
		slot_a.define_singleton_method(:next_proposal) { |_d| prop_plus_3d }
		slot_b.define_singleton_method(:occurs_on?) { |_d| false }
		slot_b.define_singleton_method(:next_proposal) { |_d| prop_plus_1d }
		schedule = Calendar::Schedule.new(team: @team, location: @location)
		with_stub(@team, :slots, [ slot_a, slot_b ]) do
			assert_equal prop_plus_1d, schedule.propose(target_date)
		end
	end
	test "propose returns nil when team has no available slots" do
		schedule = Calendar::Schedule.new(team: @team)
		with_stub(@team, :slots, []) do
			assert_nil schedule.propose(Date.current)
		end
	end

	# ============================================================================
	# Export
	# ============================================================================

	test "export delegates filtered events to Calendar::ICalendar and returns ICS string" do
		schedule = Calendar::Schedule.new(team: @team)
		ics      = schedule.export(name: "Senior A Schedule", host: "mudclub.test", kinds: :match)
		assert_kind_of String, ics
		assert_includes ics, "BEGIN:VCALENDAR"
		assert_includes ics, "END:VCALENDAR"
		assert_includes ics, @match_event.name
		assert_not_includes ics, @train_event.name
	end
end
