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
# app/models/core/team_target.rb
# ================================================
# Team targets for monthly and yearly development
# ================================================
class TeamTarget < ApplicationRecord
	#-------------------------------------
	# Included concerns
	#-------------------------------------
	include Training::Concerns::TargetBearing

	#-------------------------------------
	# Class relationships
	#-------------------------------------
	belongs_to :team


	#-------------------------------------
	# Convenience scopes
	#-------------------------------------
	scope :global, -> { where(month: 0) }
	scope :plan, -> { where("month>0") }
	scope :monthly, ->(month) { where(month: month) }

	#-------------------------------------
	# Validations
	#-------------------------------------
	validates :completion, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }

	# -------------------------------------
	# General API
	# -------------------------------------
	# Traffic light status helper
	def status
		case completion
		when 0       then :red
		when 1..33   then :orange
		when 34..66  then :yellow
		when 67..89  then :lime
		when 90..100 then :green
		end
	end

	class << self
		# Let TargetBearing handle TeamTarget attributes
		def assign_bearing_attributes(bearing, attrs)
			bearing.month      = attrs[:month]      if attrs.key?(:month)
			bearing.completion = attrs[:completion] if attrs.key?(:completion)
		end

		protected

		def uniqueness_key(attrs)
			t = attrs.fetch(:target_attributes, {})

			[
				attrs[:month].to_i,
				t[:concept].to_s.downcase,
				t[:focus].to_s,
				t[:aspect].to_s
			]
		end
	end
end
