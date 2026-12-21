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

# app/models/core/user_action.rb
# ================================================
# handle log of actions performed by users on the server.
# ================================================
class UserAction < ApplicationRecord
	localized_as "core.user_action"

	#-------------------------------------
	# Included concerns
	#-------------------------------------
	include DomainEntity

	#-------------------------------------
	# Associations
	#-------------------------------------
	self.inheritance_column = "not_sti"
	belongs_to :user
	belongs_to :club, optional: true

	#-------------------------------------
	# Scopes
	#-------------------------------------
	scope :logs, -> { order(updated_at: :desc) }
	scope :by_user, ->(user) { filter_by_id(:user_id, user).order(updated_at: :desc) }
	scope :by_kind, ->(kind) { filter_by_id(:kind_id, kind).order(updated_at: :desc) }
	scope :for_club, ->(club) { where(club_id: club&.id) }
	scope :latest, -> { order(updated_at: :desc).first(10) }
	enum :kind, %i[enter exit created updated deleted imported exported]

	#-------------------------------------
	# General API
	#-------------------------------------
	# return a standardised string for this user_action datetime
	def date_time
		self.updated_at.localtime.strftime("%Y/%m/%d %H:%M")
	end

	# clear UserAction log - scoped by user and/or club
	def self.clear(user = nil, club: nil)
		scope = all
		scope = scope.where(user_id: user.id) if user
		scope = scope.for_club(club) if club
		scope.delete_all
		user&.user_actions&.reset
	end

	# Clear links for user actions pointing to a specific url
	def self.prune(url)
		UserAction.where(url:).each { |u_a| u_a.update(url: "#", modal: nil) }
	end
end
