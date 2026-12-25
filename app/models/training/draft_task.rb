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

# app/models/training/draft_task.rb
# ================================================
# Training event Task draft
# ================================================
class Training::DraftTask < ApplicationRecord
	self.table_name = "draft_tasks"

	#-------------------------------------
	# Included concerns
	#-------------------------------------
	include Training::Concerns::TaskLike
	include Publishable

	#-------------------------------------
	# Class relationships
	#-------------------------------------
	belongs_to :session, class_name: "Training::DraftSession",
						foreign_key: :draft_session_id, inverse_of: :tasks

	acts_as_list column: :order, scope: :session

	delegate :team, :club, to: :session
end
