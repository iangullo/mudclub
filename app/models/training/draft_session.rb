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

# app/models/training/draft_session.rb
# ================================================
# Draft versions for Training sessions
# ================================================
class Training::DraftSession < ApplicationRecord
	#-------------------------------------
	# Specific Object relationships
	#-------------------------------------
	has_many :session_targets, class_name: "Training::DraftSessionTarget", dependent: :destroy,
					foreign_key: :draft_session_id, inverse_of: :session

	has_many :tasks, -> { order(order: :asc).includes(:drill).with_rich_text_remarks },
					class_name: "Training::DraftTask", dependent: :destroy,
					foreign_key: :draft_session_id, inverse_of: :session

	#-------------------------------------
	# Included concerns
	#-------------------------------------
	include Training::Concerns::SessionLike
	include Publishable

	#-------------------------------------
	# General API hooks
	#-------------------------------------
	def presenter = @presenter ||= Presenter.new(self.published)
end
