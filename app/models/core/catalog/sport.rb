# app/models/core/catalog/sport.rb
module Catalog
	module Sport
		class Base < Catalog::Base
			domain "sport"
		end

		# Every Sport court_mode entry should provide:
		#
		# id          Persistent identifier
		# description Human-readable description
		# dimensions  width - height (synonim for length)
		class CourtModes < Base
			CATALOG = {}.freeze
		end

		# Every Sport DiagramElement entry should provide:
		#
		# id          Persistent identifier
		# category    entry category
		# editor			editor action definition hash
		# description Human-readable description
		class DiagramElements < Base
			CATALOG = {
				# Generic equipment
				cone: {
					id: 4,
					category: :symbol,
					group: :equipment,
					editor: { action: :add },
					description: "Training cone."
				},

				ball: {
					id: 5,
					category: :symbol,
					group: :equipment,
					editor: { action: :add },
					description: "Ball."
				},

				# Generic drawing actions
				move: {
					id: 10,
					category: :action,
					group: :movement,
					editor: { action: :draw },
					path: {
						curve: true,
						style: :solid,
						ending: :arrow
					}
				},

				pass: {
					id: 11,
					category: :action,
					group: :ball,
					editor: { action: :draw },
					path: {
						curve: false,
						style: :dashed,
						ending: :arrow
					}
				}
			}.freeze
		end

		# Canonical types of Sport Drill categories
		# Extensible with user-defined categories
		class DrillCategories < Base
			CATALOG = {
				warmup:       { id: 1 },
				offense:      { id: 2 },
				defense:      { id: 3 },
				conditioning: { id: 4 },
				briefing:     { id: 5 },
				recovery:     { id: 6 },
				scouting:     { id: 7 },
				strategy:     { id: 8 },
				other:        { id: 100 }
			}.freeze
		end

		# Every Sport Period entry should provide:
		#
		# id          Persistent identifier
		# description Human-readable name
		# category    :summary, :regular, :extra, :break, ...
		# order       Display / chronological order
		# total       Whether it aggregates the whole event
		# duration    Optional duration (minutes, seconds...)
		class Periods < Base
			CATEGORIES = %i[summary regular interval extra shootout].freeze
			CATALOG = {}.freeze
		end

		# Every Sport rule entry should provide:
		#
		# id          Persistent identifier
		# description Human-readable description
		# players     Players per team
		# periods     Number of regulation periods
		# duration    Minutes per period (optional)
		# governing   Governing organization (optional)
		# variant     Logical family (optional)
		class Rules < Base
			CATALOG = {}.freeze
		end

		# Every Sport statistic entry should provide:
		#
		# id          Persistent identifier.
		#
		# family      Logical grouping.
		#             Examples:
		#               :scoring
		#               :shooting
		#               :defense
		#               :discipline
		#
		# kind        Semantic role within its family.
		#             Examples:
		#               :made
		#               :attempt
		#               :assist
		#               :time
		#
		# description Human-readable description (optional).
		#
		# usage       Contexts where the statistic is applicable.
		#             e.g.
		#               %i[match training reports boxscore]
		#
		# editable    Whether users may edit the value.
		#
		# aggregate   Aggregate function when combining records.
		#             e.g.
		#               :sum
		#               :average
		#               :minimum
		#               :maximum
		#
		# unit        Display unit.
		#             e.g.
		#               :points
		#               :goals
		#               :seconds
		#               :meters
		#               :matches
		#
		# minimum     Minimum accepted value.
		# maximum     Maximum accepted value.
		# step        Increment for editors.
		# size        Suggested display width.
		#
		# components  Statistics computed from other statistics.
		#
		# points      Point value represented by this statistic,
		#             when applicable.
		#
		class Statistics < Base
			FAMILIES = %i[
				scoring
				shooting
				defense
				offense
				discipline
				time
				physical
			].freeze

			AGGREGATES = %i[
				sum
				average
				minimum
				maximum
				count
			].freeze

			USAGES = %i[
				match
				training
				reports
				boxscore
			].freeze

			CATALOG = {}.freeze
		end
	end
end
