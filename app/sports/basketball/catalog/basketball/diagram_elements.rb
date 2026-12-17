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

# app/sports/basketball/catalog/basketball/diagram_elements.rb
# ================================================
# Basketball diagram elements — symbols and drawing actions
# available when authoring basketball diagrams. Merges on top of
# Catalog::Sport::DiagramElements (cone, ball, move, pass defaults).
# ================================================
module Catalog
	module Basketball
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
	end
end
