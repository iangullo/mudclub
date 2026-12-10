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
# app/models/concerns/draftable.rb
# ================================================
# Declares that a class can be edited using
# Auxiliary Draft models
# ================================================
module Draftable
	extend ActiveSupport::Concern

	#-------------------------------------
	# Additional concerns to include
	#-------------------------------------
	include DomainEntity

	# -------------------------------------------------------------------------
	# Public API
	# -------------------------------------------------------------------------
	class_methods do
		def draft_class_name
			"#{name.deconstantize}::Draft#{name.demodulize}"
		end

		def draft_class
			draft_class_name.constantize
		end
	end

	def canonical?  = true
	def draft?      = false
	def draft_class = self.class.draft_class

	def build_draft!(author: nil)
	  draft_class.build_from!(self, author:)
	end
end
