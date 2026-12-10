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

# app/models/training/task.rb
# ================================================
# Training event Task management
# ================================================
class Training::Task < ApplicationRecord
	self.table_name = "tasks"

	#-------------------------------------
	# Included concerns
	#-------------------------------------
	include Training::Concerns::TaskLike
	include Draftable

	#-------------------------------------
	# Class relationships
	#-------------------------------------
	belongs_to :event, class_name: "Calendar::Event"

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
end
