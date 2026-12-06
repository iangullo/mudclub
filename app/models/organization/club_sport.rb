# MudClub - Simple Rails app to manage a team sports club.
# Copyright (C) 2024  Iván González Angullo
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
class ClubSport < ApplicationRecord
	localized_as "organization.club_sport"

	belongs_to :club
	belongs_to :sport

	# Return the sport-specific implementation (Basketball, Football, …) so
	# callers never have to cast manually. Falls back to the generic Sport
	# when the sport's name has no registered subclass.
	def sport
			super&.specific_or_self
	end
end
