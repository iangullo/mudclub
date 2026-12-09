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
# app/models/concerns/focused_target_bearing.rb
# ================================================
# Shared behaviour for Objects that add focused/aspec to targets
# namely DrillTarget, DraftDrillTarget, EventTarget & TeamTarget
# ================================================
module FocusedTargetBearing
	extend ActiveSupport::Concern

	#-------------------------------------
	# Included Modules
	#-------------------------------------
	include TargetBearing

	# -------------------------------------------------------------------------
	# Public API
	# -------------------------------------------------------------------------

	# wrapper to get aspect of associated Target
	def aspect
		self.target.aspect_before_type_cast
	end

	# wrapper to get focus of associated Target
	def focus
		self.target.focus_before_type_cast
	end

	class_methods do
		# Map received attrs to a related Target
		def assign_target_attributes(target, attrs)
			super

			t = attrs.fetch(:target_attributes, {})
			target.focus  = enum_value(t[:focus])  if t[:focus].present?
			target.aspect = enum_value(t[:aspect]) if t[:aspect].present?
		end

		# ensure correct definition of required attributes
		def canonical_target_attributes(attrs)
			t = attrs.fetch(:target_attributes, {})
			super.merge(focus:  t[:focus], aspect: t[:aspect])
		end

		# ensure creation of associated target if required
		def nest_create(**attrs)
			new(**attrs.except(:aspect, :focus)).tap do |bearing|
				bearing.build_target
				bearing.target.aspect = attrs[:aspect]
				bearing.target.focus  = attrs[:focus]
			end
		end

		protected

			def uniqueness_key(attrs)
				target = attrs[:target_attributes] || {}

				[
					target[:concept].to_s.downcase,
					target[:focus].to_s,
					target[:aspect].to_s
				]
			end
	end
end
