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

# app/models/training/concerns/session_task_like.rb
# ================================================
# Shared behaviour for Training Session task-related models
# ================================================
module Concerns
	module SessionTaskLike
		extend ActiveSupport::Concern

		#-------------------------------------
		# Ensure loading of..
		#-------------------------------------
		included do
			# Localization
			localized_as "training.task"

			# Common object relationships
			self.inheritance_column = "not_sti"
			belongs_to :drill
			has_rich_text :remarks

			# TODO: scope will become :session
			acts_as_list column: :order, scope: :event
		end

		#-------------------------------------
		# Additional concerns to include
		#-------------------------------------
		include DomainEntity

		# -------------------------------------
		# General API
		# -------------------------------------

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
			drill&.nice_string || Drill.val(:default)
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
