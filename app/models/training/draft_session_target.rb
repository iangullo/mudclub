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

# app/models/training/draft_session_target.rb
# ================================================
# Training draft session targets
# ================================================
class Training::DraftSessionTarget < ApplicationRecord
	self.table_name =  "draft_session_targets"

	#-------------------------------------
	# Associations
	#-------------------------------------
	belongs_to :session, class_name: "Training::DraftSession",
						 foreign_key: :draft_session_id, inverse_of: :session_targets

	#-------------------------------------
	# Included concerns
	#-------------------------------------
	include Training::Concerns::SessionTargetLike
	include Publishable
end
