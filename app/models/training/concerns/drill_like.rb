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
# app/models/training/concerns/drill_like.rb
# ================================================
# Shared behaviour for Drill draft/canonical models
# ================================================
module Training
	module Concerns
		module DrillLike
			extend ActiveSupport::Concern

			# -------------------------------------------------------------------------
			# Ensure loading of...
			# -------------------------------------------------------------------------
			included do
				localized_as "training.drill"

				# Common Drill-like class relationships
				belongs_to :sport, optional: true
				belongs_to :author, class_name: "Person", optional: true
				belongs_to :category, class_name: "Training::DrillCategory", foreign_key: :category_id, optional: true

				has_many :targets, class_name: "Training::Target", through: :drill_targets

				accepts_nested_attributes_for :skills, reject_if: :all_blank, allow_destroy: true
				accepts_nested_attributes_for :drill_targets, reject_if: :all_blank, allow_destroy: true
				accepts_nested_attributes_for :targets, reject_if: :all_blank, allow_destroy: true
				accepts_nested_attributes_for :steps, reject_if: :all_blank, allow_destroy: true

				# Attached files
				has_one_attached :playbook
				has_rich_text :explanation	# DEPRECATED

				# Determine whether the object is identifiable
				def identified?
					name.present? && category_id.to_i.positive? && sport.present?
				end
			end

			# -------------------------------------------------------------------------
			# Public API
			# -------------------------------------------------------------------------

			# compatibility reader
			# TODO: drop once views are migrated
			def kind
				category
			end

			# wrapper to return renderable image to self court_mode
			def court_img
				SymbolRegistry.image_data_url(self.court_symbol, width: "640", height: "auto")
			end

			# human name of a specific :court
			def court_key
				self.sport.court_key(self.court_mode)
			end

			# setter for court mode from symbol/string or id
			def court_mode=(value)
				if value.is_a?(String) || value.is_a?(Symbol)
					entry = sport.court_modes.fetch(value)
					value = entry.id if entry
				end

				super(value)
			end

			# human name of a specific :court
			def court_name
				self.sport.court_name(self.court_mode)
			end

			# wrapper to return image symbol to self court_mode
			def court_symbol
				self.sport.specific.symbol(self.court_mode, type: :court)
			end

			# check if drill (or associations) has changed
			def modified?
				super ||
					steps.any?(&:modified?) ||
					skills.any?(&:modified?) ||
					drill_targets.any?(&:modified?)
			end

			# A longer string with kind included
			def nice_string
				cad = self.category_id ? ("#{self.category.name} | ") : ""
				cad = cad + (self.name ? self.name : Training::Drill.val(:default))
				cad
			end

			# Array of print strings for associated skills
			def print_skills
				print_names(self.skills)
			end

			# Array of print strings for associated targets
			def print_targets(array: true)
				zero = !array
				cad  = (array ? [] : "")
				self.drill_targets.each do |tgt|
					if array
						cad << tgt.to_s
					else
						if zero
							zero = false
							cad  = tgt.to_s
						else
							cad += "\n\t#{tgt}"
						end
					end
				end
				cad
			end

			# return the season of last update for a Drill.
			def season_string
				season = Season.where("start_date <= ? and end_date >= ?", self.updated_at, self.updated_at).distinct.first
				season&.name || Season.last&.name
			end

			def sport = super&.specific

			# temporary wrappers to access :explanation as Step 1 :explanation
			def step_explanation(order = 1)
				steps.find_by(order:)&.explanation
			end

			def step_explanation=(value, order = 1)
				step = steps.find_or_initialize_by(order:)
				step.explanation = value
				step.save!
			end

			def target_model = drill_targets.klass

			#-------------------------------------
			# Internal support methods
			#-------------------------------------

			private

				def print_names(obj_array)
					i = 0
					aux = ""
					obj_array.each { |obj|
						aux = (i == 0) ? obj.concept : aux + "; " + obj.concept
						i += 1
					}
					aux
				end
		end
	end
end
