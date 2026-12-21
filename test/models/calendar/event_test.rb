require "test_helper"

class Calendar::EventTest < ActiveSupport::TestCase
	# ── Dispatch ───────────────────────────────────────────────

	test "specific returns self for unspecialized kinds" do
		e = build_event(kind: :meeting)
		assert_same e, e.specific
	end

	test "specific returns the specialization subclass" do
		%i[match session holiday].each do |kind|
			e = build_event(kind:)
			assert_instance_of Calendar::Event.specialization_for(kind), e.specific,
				"expected #{kind} to cast to its specialization"
		end
	end

	test "specific does not lose attributes through becomes" do
		e = persisted_match
		spec = e.specific
		assert_equal e.id, spec.id
		assert_equal e.attributes, spec.attributes
	end

	test "specific does not memoize (attributes stay current)" do
		e = build_match
		first = e.specific
		e.name = "changed"
		second = e.specific
		refute_same first, second
		assert_equal "changed", second.name
	end

	# ── Presenter dispatch ─────────────────────────────────────

	test "presenter returns subclass presenter" do
		assert_instance_of Calendar::Holiday::Presenter,          build_holiday.presenter
		assert_instance_of Competition::Match::Presenter,         build_match.presenter
		assert_instance_of Training::Session::Presenter,          build_session.presenter
	end

	test "presenter falls back to base for unspecialized kinds" do
		assert_instance_of Calendar::Event::Presenter, build_event(kind: :meeting).presenter
	end

	test "presenter is memoized" do
		e = build_match
		assert_same e.presenter, e.presenter
	end

	# ── Shared prepare_defaults / apply_schedule ───────────────

	test "prepare_defaults sets name and delegates date to apply_schedule" do
		e = build_event(kind: :meeting)
		e.prepare_defaults(start_date: "2026-03-15")
		assert_equal e.kind_label, e.name
	end

	test "apply_schedule is a no-op on base" do
		e = build_event(kind: :meeting, start_time: nil)
		e.prepare_defaults(start_date: "2026-03-15")
		assert_nil e.start_time  # base doesn't schedule unspecialized kinds
	end

	# ── title_action_prefix ────────────────────────────────────

	test "title_action_prefix renders action labels correctly" do
		I18n.with_locale(:en) do
			e = persisted_match
			assert_match(/edit/i,   e.title_action_prefix)
			assert_match(/copy/i,   e.title_action_prefix(copy: true))
			assert_equal "",        e.title_action_prefix(show: true)

			new_event = build_match
			assert_match(/create/i, new_event.title_action_prefix)
		end
	end

	# ── Generic features ──────────────────────────

	test "display? always shows team events, hides only teamless sessions" do
		assert build_match.display?             # team present
		assert build_session.display?           # team present
		assert build_holiday.display?           # no team, non-session
		refute build_session(team: nil).display? # no team + session = data error
	end

	test "time_string includes end_time for sessions" do
		e = build_session(start_time: Time.zone.parse("2026-03-15 18:00"), duration: 90)
		s = e.time_string
		assert_match(/18[:'’]?00/, s, "start time must appear")
		assert_match(/19[:'’]?30/, s, "end time must appear (18:00 + 90m = 19:30)")
	end

	test "generic returns base Calendar::Event for specialized instances" do
		%i[match session holiday].each do |kind|
			klass = Calendar::Event.specialization_for(kind)
			assert klass, "#{kind} has no specialization registered in EventKinds"

			e    = build_event(kind:)
			spec = e.specific
			assert_instance_of klass, spec, "#{kind}: specific must be the registered subclass"

			generic = spec.generic
			assert_instance_of Calendar::Event, generic, "#{kind}: generic must be base Event"
			assert_equal spec.attributes, generic.attributes,
				"#{kind}: generic must share attributes with spec"
			assert_equal spec.kind, generic.kind, "#{kind}: generic must preserve kind"
			assert_equal "event",    generic.class.model_name.singular_route_key,
				"#{kind}: generic must derive :event route key"
			assert_equal "events", generic.class.model_name.route_key,
				"#{kind}: generic must derive the events route key"
			assert_equal "event",  generic.class.model_name.singular_route_key,
				"#{kind}: generic must derive the event singular route key"
		end
	end

	test "generic returns self for a base Calendar::Event" do
		e = build_event(kind: :meeting)
		assert_same e, e.generic
	end

	test "generic does not affect the specific instance" do
		e    = build_match
		spec = e.specific
		_    = spec.generic
		assert_instance_of Competition::Match, spec,
			"calling generic must not mutate the specific instance"
	end

	test "Calendar::Event.prepare returns specific subclass with team attached" do
		team = teams(:senior_a)

		session = Calendar::Event.prepare(team_id: team.id, club_id: team.club_id, kind: :training, start_date: Date.current.to_s)
		assert_instance_of Training::Session, session
		assert_instance_of Training::Session::Presenter, session.presenter
		assert_equal team, session.team

		match = Calendar::Event.prepare(team_id: team.id, club_id: team.club_id, kind: :match, start_date: Date.current.to_s)
		assert_instance_of Competition::Match, match
		assert_instance_of Competition::Match::Presenter, match.presenter
		assert_equal team, match.team
	end

	# ── Scopes (small regression set) ──────────────────────────

	test "scopes filter by kind" do
		m = persisted_match
		s = build_session.tap(&:save!)
		h = build_holiday.tap(&:save!)

		assert_includes Calendar::Event.matches.all,    m
		refute_includes Calendar::Event.matches.all,    s
		assert_includes Calendar::Event.sessions.all,   s
		assert_includes Calendar::Event.holidays.all,   h
	end
end
