# MudClub - Simple Rails app to manage a team sports club.
# Copyright (C) 2025  Iván González Angullo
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

# app/models/training/step.rb
# ================================================
# Handles Steps for Drills/Plays. Each step belongs to a parent drill.
# ================================================
class Training::Step < ApplicationRecord
	self.table_name = "steps"

	#-------------------------------------
	# Included Modules
	#-------------------------------------
	include Training::Concerns::StepLike
	include Draftable

	#-------------------------------------
	# Class relationships
	#-------------------------------------
	belongs_to :drill, class_name: "Training::Drill", touch: true
	has_paper_trail
	has_rich_text :explanation
	has_one_attached :diagram

	private
		def owner = drill
end
