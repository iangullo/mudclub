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

	def rules_limits = rules_config.rules_limits

	# ── Match Presenters ─────────────────────────────────────
	def match_show(event)             = match_presenter.match_fields(event, edit: false)
	def match_form(event, new: false) = match_presenter.match_fields(event, edit: true, new:)

	def outings_table(event, outings, edit: false, rdx: nil)
		match_presenter.outings_table(event, outings, edit:, rdx:)
	end

	def stats_table(event, edit: false, rdx: nil)
		match_presenter.stats_table(event, edit:, rdx:)
	end

	# ── Training Presenters ──────────────────────────────────
	def athlete_training_stats_show(event, athlete_id:)
		training_presenter.show(event, athlete_id:)
	end

	def athlete_training_stats_form(event, athlete_id:)
		training_presenter.form(event, athlete_id:)
	end

	# ── Symbols ──────────────────────────────────────────────
	def symbol(concept, type: :object, variant: "default")
		try_symbol(concept, namespace: self.name, type:, variant:) || super
	end

	def default_settings
		generic_settings.deep_merge(
			scoring: { sets: false, points: :pts },
			limits:  DEFAULT_LIMITS
		)
	end

	private
		def rules_config       = @rules_config       ||= Rules::BasketballConfig.new(self)
		def match_presenter    = @match_presenter    ||= Presenters::BasketballMatch.new(self)
		def training_presenter = @training_presenter ||= Presenters::BasketballTraining.new(self)

		# Compatibility wrappers for private methods called via `send` in BasketballTest
		def show_shooting_data(...)  = training_presenter.send(:show_shooting_data, ...)
		def match_score_fields(...)  = match_presenter.send(:match_score_fields, ...)
end
