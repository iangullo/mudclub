# app/models/core/catalog/sport.rb
module Catalog
	module Sport
		class Base < Catalog::Base
			domain "sport"
		end

		# Canonical types of Sport Drill categories
		# Extensible with user-defined categories
		class DrillCategories < Catalog::Base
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

		# Every Sport court_mode entry should provide:
		#
		# id          Persistent identifier
		# description Human-readable description
		# dimensions  width - height (synonim for length)
		class CourtModes < Catalog::Base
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
		class Rules < Catalog::Base
			CATALOG = {}.freeze
		end

		# Every Sport Period entry should provide:
		#
		# id          Persistent identifier
		# description Human-readable name
		# category    :summary, :regular, :extra, :break, ...
		# order       Display / chronological order
		# total       Whether it aggregates the whole event
		# duration    Optional duration (minutes, seconds...)
		class Periods < Catalog::Base
			CATEGORIES = %i[summary regular interval extra shootout].freeze
			CATALOG = {}.freeze
		end

		# Every Sport Diagram object entry should provide:
		#
		# id          Persistent identifier
		# category    entry category
		# editor			editor action definition hash
		# description Human-readable description
		class Objects < Catalog::Base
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

		class Statistics < Catalog::Base
			CATALOG = {
				played:   { id: 1, unit: :matches, aggregate: :sum  },
				won:      { id: 2, unit: :matches, aggregate: :sum },
				lost:     { id: 3, unit: :matches, aggregate: :sum },
				drawn:    { id: 4, unit: :matches, aggregate: :sum  },
				scored:   { id: 5, unit: :points, aggregate: :sum  },
				conceded: { id: 6, unit: :points, aggregate: :sum }
			}.freeze
		end
	end
end
