require "test_helper"


class Calendar::HolidayTest < ActiveSupport::TestCase
	def holiday(**attrs) = build_holiday(**attrs).specific

	test "apply_schedule sets full-day event at location 0" do
		e = holiday
		e.prepare_defaults(start_date: "2026-03-15")
		assert_equal Date.new(2026, 3, 15), e.start_time.to_date
		assert_equal 1440, e.duration
		assert_equal 0,    e.location_id
	end

	test "symbol resolves to holiday concept in sport namespace" do
		sym = holiday.symbol
		assert_equal "holiday", sym[:concept]
		assert_equal "sport",   sym[:options][:namespace]
	end

	test "title includes name when printing" do
		I18n.with_locale(:en) do
			e = holiday(name: "Christmas")
			assert_equal "Holiday: Christmas", e.title(show: true, print: true)
			assert_equal "Holiday",            e.title(show: true)
		end
	end

	test "destroy removes team copies within the same season" do
		season = Season.search_date(Date.current)
		skip "no active season fixture" unless season

		h = holiday(name: "Bank Holiday", start_time: Date.current.beginning_of_day).tap(&:save!)

		copies = h.club.teams.for_season(season.id).map do |t|
			Calendar::Holiday.create!(
				kind: :holiday, club: h.club, team: t, location: h.location,
				name: h.name, start_time: h.start_time
			)
		end

		h.destroy
		copies.each { |c| assert_nil Calendar::Holiday.find_by(id: c.id) }
	end
end
