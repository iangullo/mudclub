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
# Basketball catalog namespace.
#
# The module carries no data — it exists to ensure every basketball
# catalog class inherits the "sport.basketball" domain, so localization
# lookups resolve under `sport.basketball.<catalog>.values.<key>`.
#
# Individual catalogs live in the subdirectory:
#   court_modes.rb, diagram_elements.rb, drill_categories.rb,
#   periods.rb, rules.rb, statistics.rb
# ================================================
module Catalog
	module Basketball
		# Every catalog class defined inside this module gets its
		# `catalog_domain` set to "sport.basketball" automatically. The
		# guard skips non-Base classes (like the namespace itself) and
		# the CATALOG hash when it's added to a class body.
		def self.const_added(name)
			super
			return if name == :CATALOG

			value = const_get(name)
			return unless value.is_a?(Class) && value < Catalog::Base

			value.domain "sport.basketball"
		end
	end
end
