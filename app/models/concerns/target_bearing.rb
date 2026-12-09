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
# ================================================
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

	#-------------------------------------
	# Additional concerns to include
	#-------------------------------------
	include DomainEntity

	# -------------------------------------------------------------------------
	# Public API
	# -------------------------------------------------------------------------
	def assign_bearing_attributes(attrs)
		self.class.assign_bearing_attributes(self, attrs)
	end

	def assign_from(attrs)
		assign_order(attrs[:priority]) if attrs.key?(:priority)
		assign_bearing_attributes(attrs)
		assign_target_from(attrs)
		self
	end

	# by default, TargetBearing objects use :priority to order collections
	def assign_order(position)
		self.priority = position if self.respond_to?(:priority=)
	end

	def to_s
		"#{priority_text}#{target&.concept}"
	end

	class_methods do
		# Hook: assign extra Target attributes.
		def assign_target_attributes(target, attrs)
			t = attrs[:target_attributes] || {}

			target.concept = t[:concept]&.strip if t[:concept].present?
		end

		def assign_bearing_attributes(_bearing, _attrs)
		end

		# returns normalised enum value for a form passed value
		def enum_value(value)
			value.to_s.match?(/\A\d+\z/) ?
				value.to_i :
				value.to_sym
		end

		# Find or build one TargetBearing object.
		def fetch(collection: nil, **attrs)
			attrs = attrs.to_h.deep_symbolize_keys
			bearing =
				collection&.find_by(id: attrs[:id]) ||
				find_by(id: attrs[:id]) ||
				collection&.build ||
				new

			bearing.assign_from(attrs)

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

		# Aligns the passed TargetBearing collection with
		# input from a form submission
		def synchronize_from_params(collection:, params:)
			rows     = sanitize(params)
			keep     = []
			modified = false

			transaction do
				rows.each.with_index(1) do |attrs, priority|
					if destroying?(attrs)
						if attrs[:id].present?
							collection.find_by(id: attrs[:id])&.destroy!
							modified = true
						end
						next
					end

					bearing = fetch(collection:, **attrs)
					bearing.assign_order(priority)

					yield(bearing) if block_given?

					was_new = bearing.new_record?
					bearing.save!
					modified ||= was_new || bearing.previous_changes.present?

					keep << bearing.id
				end

				collection.where.not(id: keep.compact).find_each do |bearing|
					bearing.destroy!
					modified = true
				end
			end
			modified
		end

		protected

			# Hook: determine duplicate rows.
			def uniqueness_key(attrs)
				target = attrs[:target_attributes] || {}

				[
					target[:concept].to_s.downcase
				]
			end

			# Hook: attributes to build or locate the Target.
			def canonical_target_attributes(attrs)
				target = attrs.fetch(:target_attributes, {})

				{
					id:      target[:id],
					concept: target[:concept]
				}
			end


		private
			def normalize(attrs)
				attrs = attrs.to_h.deep_symbolize_keys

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

	def assign_target_from(attrs)
		self.target = find_or_build_target(attrs)
	end

	def find_or_build_target(attrs)
		attributes = self.class.canonical_target_attributes(attrs)

		Target.fetch(**attributes) ||
		Target.new.tap do |target|
			self.class.assign_target_attributes(target, attrs)
		end
	end

	private

		def priority_text
			return "" unless respond_to?(:priority)
			return "" unless priority.present?
			return "" unless priority.positive?

			"(#{priority}) "
		end
end
