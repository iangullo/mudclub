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

# app/models/training/session.rb
# ================================================
# Event specialization for Training sessions
# ================================================
class Training::Session < Calendar::Event
	#-------------------------------------
	# Training Session specific relationships
	#-------------------------------------
	has_many :session_targets, class_name: "Training::SessionTarget",
					foreign_key: :event_id, inverse_of: :session, dependent: :destroy

	has_many :tasks, -> { order(order: :asc).includes(:drill).with_rich_text_remarks },
					class_name: "Training::Task",
					foreign_key: :event_id, inverse_of: :session, dependent: :destroy

	#-------------------------------------
	# Included concerns
	#-------------------------------------
	include Training::Concerns::SessionLike
	include Draftable

	#-------------------------------------
	# General API hooks
	#-------------------------------------

	def modified?
		res = super

		unless res
			res = self.session_targets.any?(&:saved_changes?)
			unless res
				res = self.tasks.any?(&:saved_changes?)
			end
		end
	end

	def presenter = @presenter ||= Presenter.new(self)
end
