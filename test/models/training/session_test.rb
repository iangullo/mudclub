require "test_helper"

class Training::SessionTest < ActiveSupport::TestCase
	def session(**attrs)           = build_session(**attrs).specific
	def persisted_session(**attrs) = session(**attrs).tap(&:save!)

	# ── relationships ─────────────────────────────────────────

	test "session exposes training targets asnd tasks" do
		assert Training::Session.reflect_on_association(:session_targets)
		assert Training::Session.reflect_on_association(:targets)
		assert Training::Session.reflect_on_association(:tasks)
	end

	test "time_string includes end_time for sessions" do
		e = build_session(start_time: Time.zone.parse("2026-03-15 18:00"), duration: 90)
		s = e.time_string
		assert_match(/18[:'’]?00/, s, "start time must appear")
		assert_match(/19[:'’]?30/, s, "end time must appear (18:00 + 90m = 19:30)")
	end

	# ── symbol ────────────────────────────────────────────────
	test "symbol resolves to session concept in sport namespace" do
		sym = session.symbol
		assert_equal "session",       sym[:concept]
		assert_equal team.sport.name, sym[:options][:namespace]
	end

	# ── apply_schedule ────────────────────────────────────────
	test "apply_schedule falls back to 16:00 / 60m / location 0 without a slot" do
		team.slots.delete_all
		team.events.sessions.delete_all

		e = session
		e.prepare_defaults(start_date: "2026-03-15")
		assert_equal 16, e.start_time.hour
		assert_equal 60, e.duration
		assert_equal 0,  e.location_id
	end

	test "apply_schedule uses the team's next slot when one is configured" do
		team.slots.delete_all
		team.events.sessions.delete_all

		team.slots.create!(
			season:   team.season,
			location: location,
			wday:     Date.current.wday,
			start:    "18:00",       # if `start` is a time column, works; else Time.zone.parse("18:00")
			duration: 90
		)

		e = session
		e.prepare_defaults(start_date: Date.current.to_s)
		assert_equal 18, e.start_time.hour
		assert_equal 90, e.duration
		assert_equal location.id, e.location_id
	end

	# ── targets ───────────────────────────────────────────────
	test "def_targets / off_targets filter event_targets by target kind" do
		e    = persisted_session
		off   = Training::Target.create!(concept: "attack", focus: :offense)
		def_  = Training::Target.create!(concept: "guard",  focus: :defense)

		et_off = Training::SessionTarget.create!(session: e, target: off,  priority: 1)
		et_def = Training::SessionTarget.create!(session: e, target: def_, priority: 1)

		assert_equal [ et_off ], e.off_targets
		assert_equal [ et_def ], e.def_targets
	end

	# ── tasks / drills ────────────────────────────────────────
	test "work_duration sums task durations as a string" do
		e     = persisted_session
		drill = drills(:warmup)
		Training::Task.create!(session: e, drill:, duration: 15, order: 1)
		Training::Task.create!(session: e, drill:, duration: 25, order: 2)

		assert_equal "40'", e.work_duration
	end

	test "drill_list deduplicates tasks on the same drill" do
		e  = persisted_session
		d1 = drills(:warmup)
		d2 = drills(:one_v_one)
		Training::Task.create!(session: e, drill: d1, duration: 10, order: 1)
		Training::Task.create!(session: e, drill: d1, duration: 10, order: 2)
		Training::Task.create!(session: e, drill: d2, duration: 10, order: 3)

		assert_equal [ d1.id, d2.id ].sort, e.drill_list.map(&:id).sort
	end
end
