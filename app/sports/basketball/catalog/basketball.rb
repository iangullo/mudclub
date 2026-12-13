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

# app/sports/basketball/catalog/basketball.rb
# ================================================
# Set of Catalog definitions for Basketball
# ================================================
module Catalog
	module Basketball
		def self.const_added(name)
			super
			return if name == :CATALOG

			value = const_get(name)
			return unless value.is_a?(Class) && value < Catalog::Base

			value.domain "sport.basketball"
		end

		# Basketball court layouts.
		class CourtModes < Catalog::Sport::CourtModes
			CATALOG = {
				full: {
					id: 0,
					description: "Full court.",
					dimensions: { width: 28.0, height: 15.0 },
					halves: 2
				},

				half_off: {
					id: 1,
					description: "Half-court offense.",
					dimensions: { width: 14.0, height: 15.0 },
					semantic: :half,
					orientation: :offense,
					halves: 1
				},

				half_def: {
					id: 2,
					description: "Half-court defense.",
					dimensions: { width: 14.0, height: 15.0 },
					semantic: :half,
					orientation: :defense,
					halves: 1
				}
			}.freeze
		end

		# Basketball diagram elements.
		#
		# Defines every object and action available when creating
		# basketball diagrams.
		class DiagramElements < Catalog::Sport::DiagramElements
			CATALOG = {
				# ----------------------------------------------------------------------
				# Symbols
				# ----------------------------------------------------------------------

				attacker: {
					id: 1,
					category: :symbol,
					group: :people,
					editor: { action: :add, options: { label: "?" } },
					description: "Attacking player."
				},

				defender: {
					id: 2,
					category: :symbol,
					group: :people,
					editor: { action: :add, options: { label: "n" } },
					description: "Defending player."
				},

				coach: {
					id: 3,
					category: :symbol,
					group: :people,
					editor: { action: :add },
					description: "Coach."
				},

				ball: {
					description: "Basketball."
				},

				# ----------------------------------------------------------------------
				# Actions
				# ----------------------------------------------------------------------

				move: {
					description: "Player movement.",
					path: {
						curve: true,
						style: :solid,
						ending: :arrow
					}
				},

				pass: {
					description: "Ball pass.",
					path: {
						curve: false,
						style: :dashed,
						ending: :arrow
					}
				},

				dribble: {
					id: 12,
					category: :action,
					group: :ball,
					editor: { action: :draw },
					description: "Dribbling.",
					path: {
						curve: true,
						style: :wavy,
						ending: :arrow
					}
				},

				shot: {
					id: 13,
					category: :action,
					group: :ball,
					editor: { action: :draw },
					description: "Shot.",
					path: {
						curve: false,
						style: :double,
						ending: :arrow
					}
				},

				pick: {
					id: 14,
					category: :action,
					group: :movement,
					editor: { action: :draw },
					description: "Screen (pick).",
					path: {
						curve: true,
						style: :solid,
						ending: :tee
					}
				},

				handoff: {
					id: 15,
					category: :action,
					group: :ball,
					editor: { action: :draw },
					description: "Hand-off.",
					path: {
						curve: false,
						style: :double,
						ending: :none
					}
				}
			}.freeze
		end

		# Basketball drill/play categories.
		class DrillCategories < Catalog::Sport::DrillCategories
			CATALOG = {
				# --- Themes -------------------------------------------------------------
				system:                { id: 9 },
				shooting:              { id: 10 },
				rebounding:            { id: 11 },
				cuts:                  { id: 12 },
				pressure:              { id: 13 },
				inbound:               { id: 14 },
				play:                  { id: 15 },

				# --- Drill formats (NxM) ------------------------------------------------
				one_v_zero:            { id: 20 },
				one_v_one:             { id: 21 },
				one_v_one_plus_one:    { id: 22 },
				two_v_zero:            { id: 23 },
				two_v_one:             { id: 24 },
				two_v_two:             { id: 25 },
				two_v_two_plus_one:    { id: 26 },
				two_v_two_plus_two:    { id: 27 },
				three_v_zero:          { id: 28 },
				three_v_two:           { id: 29 },
				three_v_three:         { id: 30 },
				four_v_zero:           { id: 31 },
				four_v_two:            { id: 32 },
				four_v_four:           { id: 33 },
				five_v_zero:           { id: 34 },
				five_v_five:           { id: 35 },
				fiba_three_v_three:    { id: 36 }
			}.freeze
		end

		# Basketball game periods.
		class Periods < Base
			CATALOG = {
				# Summary
				tot: {
					id: 0,
					description: "Complete game.",
					total: true,
					category: :summary
				},

				# Regulation periods
				q1: {
					id: 1,
					description: "First period.",
					category: :regular,
					order: 1
				},

				q2: {
					id: 2,
					description: "Second period.",
					category: :regular,
					order: 2
				},

				q3: {
					id: 3,
					description: "Third period.",
					category: :regular,
					order: 3
				},

				q4: {
					id: 4,
					description: "Fourth period.",
					category: :regular,
					order: 4
				},

				# Optional regulation periods
				q5: {
					id: 5,
					description: "Fifth period.",
					category: :regular,
					order: 5
				},

				q6: {
					id: 6,

					description: "Sixth period.",

					category: :regular,
					order: 6
				},

				# Overtime
				ot: {
					id: 7,
					description: "Overtime.",
					category: :extra,
					order: 99
				}

			}.freeze
		end

		# defined rulesets
		class Rules < Base
			CATALOG = {

				fiba: {
					id: 0,
					description:
						"Official FIBA rules for standard five-on-five basketball.",
					players: 5,
					periods: 4
				},

				u14: {
					id: 1,
					description:
						"Adapted rules for under-14 competitions.",
					players: 5,
					periods: 4
				},

				u12: {
					id: 2,
					description:
						"Adapted rules for under-12 competitions.",
					players: 5,
					periods: 6
				},

				u10: {
					id: 3,
					description:
						"Adapted rules for under-10 competitions.",
					players: 5,
					periods: 4
				},

				u8: {
					id: 4,
					description:
						"Adapted rules for under-8 competitions.",
					players: 5,
					periods: 4
				},

				three: {
					id: 5,
					description:
						"Official FIBA 3×3 basketball rules.",
					players: 3,
					periods: 1
				}

			}.freeze
		end

		class Statistics < Sport::Statistics
			CATALOG  ={

				#
				# ----------------------------------------------------------------------
				# Scoring
				# ----------------------------------------------------------------------
				#

				sec: {
					id: 0,
					family: :scoring,
					kind: :time,
					usage: %i[match reports boxscore],
					editable: true,
					minimum: 0,
					maximum: 3960,
					size: 2,
					# units: "\"",
					step: 1
				},

				pts: {
					id: 1,
					family: :scoring,
					kind: :score,
					points: 1,
					size: 2,
					usage: %i[match reports boxscore],
					editable: false,
					sources_kind: :made,
					minimum: 0
				},

				pta: {
					id: 2,
					family: :scoring,
					kind: :attempt,
					size: 2,
					usage: %i[reports],
					editable: false,
					sources_kind: :attempt,
					minimum: 0
				},

				#
				# ----------------------------------------------------------------------
				# Free throws
				# ----------------------------------------------------------------------
				#

				fta: {
					id: 3,
					family: :shooting,
					kind: :attempt,
					points: 1,
					size: 1,
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				ftm: {
					id: 4,
					family: :shooting,
					kind: :made,
					points: 1,
					size: 1,
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				#
				# ----------------------------------------------------------------------
				# Field goals (computed)
				# ----------------------------------------------------------------------
				#

				fga: {
					id: 5,
					family: :shooting,
					kind: :attempt,
					size: 1,
					components: %i[t2a t3a],
					usage: %i[reports],
					editable: false,
					minimum: 0
				},

				fgm: {
					id: 6,
					family: :shooting,
					kind: :made,
					size: 1,
					components: %i[t2m t3m],
					usage: %i[reports],
					editable: false,
					minimum: 0
				},

				#
				# ----------------------------------------------------------------------
				# Near basket
				# ----------------------------------------------------------------------
				#

				tza: {
					id: 9,
					family: :shooting,
					kind: :attempt,
					points: 2,
					size: 1,
					usage: %i[training reports],
					editable: true,
					minimum: 0,
					step: 1
				},

				tzm: {
					id: 10,
					family: :shooting,
					kind: :made,
					points: 2,
					size: 1,
					usage: %i[training reports],
					editable: true,
					minimum: 0,
					step: 1
				},

				#
				# ----------------------------------------------------------------------
				# Mid-range
				# ----------------------------------------------------------------------
				#

				tma: {
					id: 11,
					family: :shooting,
					kind: :attempt,
					points: 2,
					size: 1,
					usage: %i[training reports],
					editable: true,
					minimum: 0,
					step: 1
				},

				tmm: {
					id: 12,
					family: :shooting,
					kind: :made,
					points: 2,
					size: 1,
					usage: %i[training reports],
					editable: true,
					minimum: 0,
					step: 1
				},

				#
				# ----------------------------------------------------------------------
				# Two-point shots
				# ----------------------------------------------------------------------
				#

				t2a: {
					id: 7,
					family: :shooting,
					kind: :attempt,
					points: 2,
					size: 1,
					components: %i[tza tma],
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				t2m: {
					id: 8,
					family: :shooting,
					kind: :made,
					points: 2,
					size: 1,
					components: %i[tzm tmm],
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				#
				# ----------------------------------------------------------------------
				# Three-point shots
				# ----------------------------------------------------------------------
				#

				t3a: {
					id: 13,
					family: :shooting,
					kind: :attempt,
					points: 3,
					size: 1,
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				t3m: {
					id: 14,
					family: :shooting,
					kind: :made,
					points: 3,
					size: 1,
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				#
				# ----------------------------------------------------------------------
				# Rebounding
				# ----------------------------------------------------------------------
				#

				drb: {
					id: 15,
					family: :rebounding,
					kind: :defensive,
					size: 1,
					usage: %i[reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				orb: {
					id: 16,
					family: :rebounding,
					kind: :offensive,
					size: 1,
					usage: %i[reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				trb: {
					id: 17,
					family: :rebounding,
					kind: :total,
					size: 1,
					components: %i[drb orb],
					usage: %i[match reports boxscore],
					editable: false,
					minimum: 0
				},

				#
				# ----------------------------------------------------------------------
				# Playmaking
				# ----------------------------------------------------------------------
				#

				ast: {
					id: 18,
					family: :playmaking,
					kind: :assist,
					size: 1,
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				to: {
					id: 20,
					family: :playmaking,
					kind: :turnover,
					size: 1,
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				#
				# ----------------------------------------------------------------------
				# Defence
				# ----------------------------------------------------------------------
				#

				stl: {
					id: 19,
					family: :defense,
					kind: :steal,
					size: 1,
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				blk: {
					id: 21,
					family: :defense,
					kind: :block,
					size: 1,
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				bla: {
					id: 22,
					family: :defense,
					kind: :blocked_against,
					size: 1,
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				#
				# ----------------------------------------------------------------------
				# Discipline
				# ----------------------------------------------------------------------
				#

				pfc: {
					id: 23,
					family: :discipline,
					kind: :committed,
					size: 1,
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				pfr: {
					id: 24,
					family: :discipline,
					kind: :received,
					size: 1,
					usage: %i[match training reports boxscore],
					editable: true,
					minimum: 0,
					step: 1
				},

				#
				# ----------------------------------------------------------------------
				# Outings
				# ----------------------------------------------------------------------
				#

				q1: {
					id: 25,
					family: :outings,
					kind: :period,
					usage: %i[match],
					editable: true,
					minimum: 0,
					maximum: 1
				},

				q2: {
					id: 26,
					family: :outings,
					kind: :period,
					usage: %i[match],
					editable: true,
					minimum: 0,
					maximum: 1
				},

				q3: {
					id: 27,
					family: :outings,
					kind: :period,
					usage: %i[match],
					editable: true,
					minimum: 0,
					maximum: 1
				},

				q4: {
					id: 28,
					family: :outings,
					kind: :period,
					usage: %i[match],
					editable: true,
					minimum: 0,
					maximum: 1
				},

				q5: {
					id: 29,
					family: :outings,
					kind: :period,
					usage: %i[match],
					editable: true,
					minimum: 0,
					maximum: 1
				},

				q6: {
					id: 30,
					family: :outings,
					kind: :period,
					usage: %i[match],
					editable: true,
					minimum: 0,
					maximum: 1
				},

				ot: {
					id: 31,
					family: :outings,
					kind: :overtime,
					usage: %i[match],
					editable: true,
					minimum: 0
				}

			}.freeze
		end
	end
end
