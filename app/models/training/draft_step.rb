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
# app/models/training/draft_step.rb
# ================================================
# Store Draft copy of a Step to support clean editing sandbox
# before edition is committed to a Drill
# ================================================
class Training::DraftStep < ApplicationRecord
	self.table_name = "draft_steps"

	#-------------------------------------
	# Included Modules
	#-------------------------------------
	include Training::Concerns::StepLike
	include Publishable
	include ShortenedModelName

	#-------------------------------------
	# Class relationships
	#-------------------------------------
	belongs_to :draft_drill, class_name: "Training::DraftDrill", inverse_of: :steps
	has_one_attached :diagram
	has_rich_text :explanation


	#-------------------------------------
	# Data validations
	#-------------------------------------
	validate :draft_prerequisites_met, on: :create

	#-------------------------------------
	# Private support methods
	#-------------------------------------
	private
		def copy_children!(src, dest)
			if src.diagram.attached?
				dest.diagram.attach(src.diagram.blob)
			else
		    dest.diagram.purge if dest.diagram.attached?
			end

			dest.explanation = src.explanation.body.to_s
		end

		def draft_prerequisites_met
			return true if draft_drill&.identified?

			errors.add(:base, "Drill missing mandatory fields")
		end

		def owner = draft_drill
end
