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

# app/models/training/concerns/task_like.rb
# ================================================
# Shared behaviour for Training Session task-related models
# ================================================
module Training
	module Concerns
		module TaskLike
			extend ActiveSupport::Concern

			#-------------------------------------
			# Ensure loading of..
			#-------------------------------------
			included do
				# Localization
				localized_as "training.task"

				# Common object relationships
				self.inheritance_column = "not_sti"
				belongs_to :drill, class_name: "Training::Drill"
				has_rich_text :remarks
			end

			# -------------------------------------
			# General API
			# -------------------------------------

			# Takes the input received from add/edit_task (f_object)
			# rebuilds self with the data received data
			def rebuild(f_object)
				self.order    = f_object[:order].to_i
				self.drill_id = f_object[:drill_id].to_i
				self.duration = f_object[:duration].to_i
				self.remarks  = f_object[:remarks] if f_object[:remarks]
			end

			# Takes the input received from add/edit task form (f_object)
			# and either reads or creates a matching Task
			class_methods do
				def fetch(attributes)
					task =
						if attributes[:id].present?
							find_by(id: attributes[:id]) || new
						else
							new
						end
					task.assign_attributes(attributes)
					task
				end
			end

			def to_s
				drill&.nice_string || Training::Drill.val(:default)
			end

			def duration_label(units: "\'")
				"#{duration}#{units}"
			end
			alias s_dur duration_label	# transitional alias

			def display_name(numbered: true)
				prefix = numbered ? format("%02d - ", order) : ""

				"#{prefix}#{self} (#{duration_label})"
			end
			alias headstring display_name	# transitional alias
		end
	end
end
