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
	belongs_to :session, class_name: "Training::Session",
						foreign_key: :event_id, inverse_of: :tasks

	acts_as_list column: :order, scope: :session

	delegate :team, :club, to: :session
end
