# test/support/event_helpers.rb
module EventHelpers
	def club     = clubs(:mudclub)
	def team     = teams(:senior_a)
	def location = locations(:home_court)

	def build_event(kind:, **attrs)
		Calendar::Event.new(
			club:, team:, location:, kind:,
			start_time: Time.current.change(hour: 18, min: 0),
			**attrs
		)
	end

	def build_match(**attrs)    = build_event(kind: :match,    **attrs)
	def build_session(**attrs)  = build_event(kind: :session,  **attrs)
	def build_holiday(**attrs)  = build_event(kind: :holiday,  team: nil, **attrs)

	def persisted_match(**attrs)
		build_match(**attrs).tap(&:save!)
	end

	# Attendance row for a specific athlete/coach on an event
	def attend(event, assignment, status: :present)
		Calendar::Attendance.create!(event:, assignment:, status:)
	end
end
