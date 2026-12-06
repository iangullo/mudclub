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
# app/models/concerns/drill_target_bearing.rb
# Shared behaviour for DrillTarget & DraftDrillTargets
# ================================================
module DrillTargetBearing
	extend ActiveSupport::Concern

	include TargetBearing

	class_methods do
		protected

			def target_lookup(attrs)
				target = attrs[:target_attributes] || {}

				{
					id:      target[:id],
					concept: target[:concept],
					focus:   target[:focus],
					aspect:  target[:aspect]
				}
			end

			def uniqueness_key(attrs)
				target = attrs[:target_attributes] || {}

				[
					target[:concept].to_s.downcase,
					target[:focus].to_s,
					target[:aspect].to_s
				]
			end

			def assign_target_attributes(target, attrs)
				t = attrs[:target_attributes] || {}

				target.focus  = parse_enum(t[:focus])  if t[:focus].present?
				target.aspect = parse_enum(t[:aspect]) if t[:aspect].present?
			end

			def parse_enum(value)
				value.to_s.length == 1 ? value.to_i : value.to_sym
			end
	end
end
