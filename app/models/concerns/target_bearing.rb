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
# app/models/concerns/target_bearing.rb
# Shared behaviour for Target-related models
# ================================================
module TargetBearing
	extend ActiveSupport::Concern

	# -------------------------------------------------------------------------
	# Ensure loading of...
	# -------------------------------------------------------------------------
	included do
		localized_as "training.target"

		self.inheritance_column = "not_sti"

		belongs_to :target
		accepts_nested_attributes_for :target, reject_if: :all_blank
	end

	# -------------------------------------------------------------------------
	# Public API
	# -------------------------------------------------------------------------

	def to_s
		"#{priority_text}#{target&.concept}"
	end

	class_methods do
		# Find or build one TargetBearing object.
		def fetch(attrs)
			attrs ||= {}

			bearing = find_by(id: attrs[:id]) || new
			bearing.assign_target(attrs)

			bearing
		end

		# Normalize nested form parameters.
		def sanitize(params)
			seen = {}
			result = []

			params.each_value do |attrs|
				attrs = normalize(attrs)

				if destroying?(attrs)
					result << attrs
					next
				end

				next if blank?(attrs)

				key = uniqueness_key(attrs)
				next if seen[key]

				seen[key] = true
				result << attrs
			end

			result
		end

		protected

			# Hook: determine duplicate rows.
			def uniqueness_key(attrs)
				target = attrs[:target_attributes] || {}

				[
					target[:concept].to_s.downcase
				]
			end

			# Hook: build or locate the Target.
			def target_lookup(attrs)
				target = attrs[:target_attributes] || {}

				{
					id:      target[:id],
					concept: target[:concept]
				}
			end

			# Hook: assign extra Target attributes.
			def assign_target_attributes(_target, _attrs)
			end

		private

			def normalize(attrs)
				attrs = attrs.deep_dup

				target = attrs[:target_attributes] ||= {}
				target[:concept] = target[:concept].to_s.strip

				attrs
			end

			def destroying?(attrs)
				attrs[:_destroy] == "1"
			end

			def blank?(attrs)
				attrs.dig(:target_attributes, :concept).blank?
			end
	end

	# -------------------------------------------------------------------------
	# Internal support
	# -------------------------------------------------------------------------

	def assign_target(attrs)
		self.priority = attrs[:priority].to_i if respond_to?(:priority=)

		lookup = self.class.target_lookup(attrs)

		self.target =
			Target.fetch(**lookup) || Target.new.tap do |target|
				target.concept = lookup[:concept]
				self.class.assign_target_attributes(target, attrs)
			end

		self
	end

	private

		def priority_text
			if respond_to?(:priority) &&
				priority.present? &&
				priority.positive?
				"(#{priority}) "
			else
				""
			end
		end
end
