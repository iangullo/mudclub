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

# app/models/training/concerns/step_like.rb
# ================================================
# Shared behaviour for Step-related models
# ================================================
module Training
	module Concerns
		module StepLike
			extend ActiveSupport::Concern

			# -------------------------------------------------------------------------
			# Ensure loading of...
			# -------------------------------------------------------------------------
			included do
				localized_as "training.step"
				self.inheritance_column = "not_sti"
				validates :order, presence: true, numericality: { only_integer: true, greater_than: 0 }
				validate :svgdata_structure
				validate :order_unique_within_owner
				default_scope { order(:order) }
				after_initialize :initialize_new_step, if: :new_record?
			end

			#-------------------------------------
			# Publicly shared API
			#-------------------------------------
			def has_text?
				explanation&.body&.to_plain_text&.strip&.present?
			end

			def has_image?
				diagram.attached?
			end

			def has_svg?
				svgdata.present?
			end

			def headstring
				"##{order}"
			end

			def representation_type
				if has_text?
					return :combo_image if has_image? && !has_svg?
					return :combo_svg   if has_svg? && !has_image?
					return :text        if !has_image? && !has_svg?
				elsif has_image? && !has_svg?
					return :image
				elsif has_svg? && !has_image?
					return :svg
				end

				:empty
			end

			# forcing use of 'basketball' as default, but open to change in future
			def sport
				owner&.sport || "basketball"
			end

			# Extracts unique step hashes from the form parameters
			class_methods do
				def passed(step_params)
					step_params.values.uniq
				end
			end

			#-------------------------------------
			# Internal support
			#-------------------------------------
			private
				# only called if new_record => setup order and copy prior svgdata
				def initialize_new_step
					return if order.present?
					return unless owner

					# Get last active step in a single query (persisted + non-destroyed)
					last_active = owner.steps.reverse_each.find do |step|
						next if step == self	# Skip if it's the current new step

						# Skip destroyed steps
						!step.marked_for_destruction? && !(step.persisted? && step._destroy == "1")
					end

					# Handle order assignment
					self.order = last_active ? last_active.order.to_i + 1 : 1

					# Copy SVG data if available
					self.svgdata = last_active.svgdata.deep_dup if last_active&.svgdata.present?
				end

				# Shared implementation — both owner types (Drill / DraftDrill) expose #steps
				def order_unique_within_owner
					return unless owner && order

					siblings = owner.steps.where(order: order)
					siblings = siblings.where.not(id: id) if persisted?

					errors.add(:order, :taken) if siblings.exists?
				end

				# Validates the structure of SVG data if present
				def svgdata_structure
					return if svgdata.blank?
					unless svgdata.is_a?(Hash)
						errors.add(:svgdata, "must be a hash")
						return
					end
					# Normalize keys upfront
					data = svgdata.with_indifferent_access
					validate_symbols(data[:symbols])
					validate_paths(data[:paths])
				end

				def validate_symbols(symbols)
					unless symbols.is_a?(Array)
						errors.add(:svgdata, "'symbols' must be an array")
						return
					end

					symbols.each do |sym|
						unless sym.is_a?(Hash)
								errors.add(:svgdata, "each symbol must be an object")
								next
						end

						sym = sym.with_indifferent_access
						id = sym[:id] || "unnamed"
						validate_symbol(id, sym)
					end
				end

				def validate_paths(paths)
					return unless paths  # Allow nil paths

					unless paths.is_a?(Array)
						errors.add(:svgdata, "'paths' must be an array")
						return
					end

					allowed_styles = %w[solid dashed wavy double]
					allowed_endings = %w[arrow tee none]

					paths.each do |path|
						unless path.is_a?(Hash)
								errors.add(:svgdata, "each path must be an object")
								next
						end

						path = path.with_indifferent_access
						id = path[:id] || "unnamed"
						validate_path(id, path, allowed_styles, allowed_endings)
					end
				end

				def validate_symbol(id, sym)
					# Required fields
					errors.add(:svgdata, "symbol #{id} must have a 'symbol_id'") unless sym[:symbol_id].is_a?(String)
					errors.add(:svgdata, "symbol #{id} must have numeric 'x' and 'y'") unless valid_position?(sym[:x], sym[:y])

					# Optional fields
					validate_transform(id, sym[:transform])
					validate_string(id, sym[:label], "label")
					validate_color(id, sym[:fill], "fill")
					validate_color(id, sym[:stroke], "stroke")
					validate_color(id, sym[:textColor], "textColor")
				end

				def validate_path(id, path, allowed_styles, allowed_endings)
					# Required fields
					errors.add(:svgdata, "path #{id} must have a 'points' array") unless valid_points?(path[:points])

					# Curve can be boolean or string representation
					unless [ true, false, "true", "false" ].include?(path[:curve])
						errors.add(:svgdata, "path #{id} must have 'curve' set to true or false")
					end

					# Optional fields
					if path[:style]
						unless allowed_styles.include?(path[:style])
							errors.add(:svgdata, "path #{id} 'style' must be one of: #{allowed_styles.join(', ')}")
						end
					end

					if path[:ending] && !allowed_endings.include?(path[:ending])
						errors.add(:svgdata, "path #{id} 'ending' must be one of: #{allowed_endings.join(', ')} or omitted")
					end

					validate_color(id, path[:stroke], "stroke")
				end

				# -- Validation Helpers --

				def valid_position?(x, y)
					x.is_a?(Numeric) && y.is_a?(Numeric)
				end

				def valid_points?(points)
					points.is_a?(Array) && points.all? { |pt| pt.is_a?(Array) && pt.size == 2 && pt.all? { |coord| coord.is_a?(Numeric) } }
				end

				def validate_transform(id, transform)
					return if transform.nil?

					unless transform.is_a?(String)
						errors.add(:svgdata, "symbol #{id} 'transform' must be a string if present")
					end
				end

				def validate_string(id, value, field)
					return if value.nil?

					unless value.is_a?(String)
						errors.add(:svgdata, "symbol #{id} '#{field}' must be a string if present")
					end
				end

				def validate_color(id, value, field)
					return if value.nil?

					unless value.is_a?(String) && value.match?(/^#(?:[0-9a-fA-F]{3}){1,2}$/)
						errors.add(:svgdata, "symbol #{id} '#{field}' must be a valid hex color")
					end
				end
		end
	end
end
