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

# app/models/training/draft_drill_target.rb
# ================================================
# Handle draft copies of Drill targets
# ================================================
class Training::DraftDrillTarget < ApplicationRecord
	self.table_name = "draft_drill_targets"
	#-------------------------------------
	# Included Modules
	#-------------------------------------
	include Training::Concerns::TargetBearing
	include Publishable

	#-------------------------------------
	# Class relations
	#-------------------------------------
	belongs_to :draft_drill, class_name: "Training::DraftDrill", inverse_of: :drill_targets
end
