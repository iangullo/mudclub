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

# app/sports/basketball/basketball.rb
# ================================================
# Extension of the Sport class to Manage Basketball as a MudClub sport
# ================================================
class Basketball < Sport
	localized_as "sport.basketball"

	# --------------------------------------------------------------------------
	# Catalogs
	# --------------------------------------------------------------------------
	CATALOGS = {
		drill_categories: Catalog::Basketball::DrillCategories,
		court_modes:      Catalog::Basketball::CourtModes,
		diagram_elements: Catalog::Basketball::DiagramElements,
		periods:          Catalog::Basketball::Periods,
		rules:            Catalog::Basketball::Rules,
		statistics:       Catalog::Basketball::Statistics
	}.freeze

	DEFAULT_LIMITS = {
		fiba:  { roster: { max: 16, min: 5 }, playing: { max: 5, min: 2 }, periods: { regular: 4, extra: 10 }, duration: { regular: 600, extra: 300 } },
		u14:   { roster: { max: 16, min: 5 }, playing: { max: 5, min: 2 }, outings: { first: 3, max: 2, min: 1 }, periods: { regular: 4, extra: 10 }, duration: { regular: 600, extra: 300 } },
		u12:   { roster: { max: 16, min: 5 }, playing: { max: 5, min: 2 }, outings: { first: 5, max: 3, min: 2 }, periods: { regular: 6, extra: 10 }, duration: { regular: 480, extra: 300 } },
		u10:   { roster: { max: 16, min: 5 }, playing: { max: 5, min: 2 }, outings: { first: 3, max: 2, min: 1 }, periods: { regular: 4, extra: 10 }, duration: { regular: 600, extra: 300 } },
		u8:    { roster: { max: 16, min: 5 }, playing: { max: 4, min: 2 }, outings: { first: 3, max: 2, min: 1 }, periods: { regular: 4, extra: 10 }, duration: { regular: 480, extra: 300 } },
		three: { roster: { max: 5,  min: 3 }, playing: { max: 3, min: 2 }, periods: { regular: 1, extra: 10 }, duration: { regular: 420, extra: 180 } }
	}.freeze

	# --------------------------------------------------------------------------
	# Delegated PORO accessors
	# --------------------------------------------------------------------------
	def default_rules(category)
		case category.age
		when 0..8   then rules[:u8]
		when 9..10  then rules[:u10]
		when 11..12 then rules[:u12]
		when 13..14 then rules[:u14]
		else             rules[:fiba]
		end
	end

	# --------------------------------------------------------------------------
	# Delegated PORO accessors
	# --------------------------------------------------------------------------

	# limits to be shown for rule sets defined in Basketball
	def limit_fields
		@limit_fields ||= [
			{ key: :periods_regular,  group: :periods,  sub_group: :regular,
				path: [ :periods, :regular ],  kind: :count,   label: term(:period, :short) },
			{ key: :duration_regular, group: :periods,  sub_group: :regular,
				path: [ :duration, :regular ], kind: :minutes, label: Stat.fld(:duration, :short) },
			{ key: :periods_extra,    group: :periods,  sub_group: :extra,
				path: [ :periods, :extra ],    kind: :count,   label: term(:overtime, :short) },
			{ key: :duration_extra,   group: :periods,  sub_group: :extra,
				path: [ :duration, :extra ],   kind: :minutes, label: Stat.fld(:duration, :short) },
			{ key: :roster_max,       group: :roster,
				path: [ :roster, :max ],       kind: :count,   label: Stat.fld(:max, :short) },
			{ key: :roster_min,       group: :roster,
				path: [ :roster, :min ],       kind: :count,   label: Stat.fld(:min, :short) },
			{ key: :playing_max,      group: :playing,
				path: [ :playing, :max ],      kind: :count,   label: Stat.fld(:max, :short) },
			{ key: :playing_min,      group: :playing,
				path: [ :playing, :min ],      kind: :count,   label: Stat.fld(:min, :short) },
			{ key: :outings_first,    group: :outings,
				path: [ :outings, :first ],    kind: :count,   label: t_path(:outings, :first) },
			{ key: :outings_max,      group: :outings,
				path: [ :outings, :max ],      kind: :count,   label: Stat.fld(:max, :short) },
			{ key: :outings_min,      group: :outings,
				path: [ :outings, :min ],      kind: :count,   label: Stat.fld(:min, :short) }
		].freeze
	end

	def limit_groups
		@limit_groups ||= {
			periods: term(:period, :plural),
			roster:  Team.fld(:roster),
			playing: t_path(:outings, :playing),
			outings: t_path(:outings, :quarter)
		}.freeze
	end

	def limit_sub_groups
		@limit_sub_groups ||= {
			regular: t_path(:periods, :regular),
			extra:   t_path(:periods, :extra)
		}.freeze
	end

	# ── Match Presenters ─────────────────────────────────────

	def match_columns
		@match_columns ||= [
			{ kind: :stat, key: :sec, hide_mobile: true },
			{ kind: :stat, key: :pts, only: :show },
			{ kind: :pair, made: :t2m, attempt: :t2a, label: :t2, hide_mobile: true },
			{ kind: :pair, made: :t3m, attempt: :t3a, label: :t3, hide_mobile: true },
			{ kind: :pair, made: :ftm, attempt: :fta, label: :ft, hide_mobile: true },
			{ kind: :stat, key: :trb },
			{ kind: :stat, key: :ast },
			{ kind: :stat, key: :stl },
			{ kind: :stat, key: :blk },
			{ kind: :stat, key: :to },
			{ kind: :stat, key: :pfc }
	].freeze
	end

	# ── Training Presenters ──────────────────────────────────
	def athlete_training_stats_show(event, athlete_id:)
		session_presenter.show(event, athlete_id:)
	end

	def athlete_training_stats_form(event, athlete_id:)
		session_presenter.form(event, athlete_id:)
	end

	def default_settings
		generic_settings.deep_merge(
			scoring: { sets: false, points: :pts },
			limits:  DEFAULT_LIMITS
		)
	end

	private
		def session_presenter = @session_presenter ||= Presenters::BasketballSession.new(self)

		# Compatibility wrappers for private methods called via `send` in BasketballTest
		def show_shooting_data(...)  = session_presenter.send(:show_shooting_data, ...)
end
