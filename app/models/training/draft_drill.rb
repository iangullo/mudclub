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
# app/models/training/draft_drill.rb
# ================================================
# Store Draft copy of a Drill to support clean editing sandbox
# before edition is committed.
# ================================================
class Training::DraftDrill < ApplicationRecord
	self.table_name = "draft_drills"

	#-------------------------------------
	# Draft Class relationship hooks
	#-------------------------------------
	has_and_belongs_to_many :skills, class_name: "Training::Skill", join_table: :draft_drills_skills
	has_many :drill_targets, class_name: "Training::DraftDrillTarget", inverse_of: :draft_drill, dependent: :destroy
	has_many :targets, through: :drill_targets
	has_many :steps, class_name: "Training::DraftStep", inverse_of: :draft_drill, dependent: :destroy

	#-------------------------------------
	# Included Modules
	#-------------------------------------
	include Training::Concerns::DrillLike
	include Publishable
	include ShortenedModelName

	#-------------------------------------
	# Public API
	#-------------------------------------

	# Appends a new blank step to the association. Kept as the canonical
	# entry point for callers that want to work with the step via
	# +draft.steps+ (e.g. a server-side "add step" action).
	def build_blank_step
			steps.build(order: next_step_order, draft_drill_id: id)
	end

	# Returns an ordered, unsaved step WITHOUT appending it to +steps+.
	# Used as the NEW_RECORD placeholder in NestedComponent: appending
	# would leak the placeholder into the rendered collection and grow the
	# association by one on every re-render.
	def new_step_placeholder
			Training::DraftStep.new(order: next_step_order, draft_drill_id: id)
	end

	# build new @draft from raw input hash given by form submittal
	# return nil if unsuccessful
	# TODO: Transitional compatibility. Remove after nested forms
	#       are complete and working.
	def rebuild(f_data)
		assign_attributes(
			f_data.slice(
				:name, :description, :material, :court_mode, :playbook
			)
		)

		if f_data.key?(:author_id)
			self.author = Person.find_by(id: f_data[:author_id]) || author
		end

		if f_data.key?(:category)
			cid = Training::DrillCategory.fetch(f_data[:category]&.strip, sport: self.sport)&.id
			self.category_id = cid || 0
		end

		check_steps(f_data[:steps_attributes])                 if f_data[:steps_attributes]
		check_skills(f_data[:skills_attributes])               if f_data[:skills_attributes]
		check_targets(f_data[:drill_targets_attributes])       if f_data[:drill_targets_attributes]

		self
	end

	#-------------------------------------
	# Internal support
	#-------------------------------------
	private
		# TODO: check_xxx methods
		# Transitional compatibility while nested forms are migrated.
		# Remove once the editor works directly with Draft associations.

		# checks skills array received and manages adding/removing
		# from the drill collection - remove duplicates from list
		def check_skills(s_array)
			# Extract and deduplicate input hashes
			a_skills = Array.new	# array to include only non-duplicates
			s_array.each do |s| # first pass
				# s[1][:name] = s[1][:name].mb_chars.titleize
				a_skills << s[1] # unless a_skills.detect { |a| a[:name] == s[1][:name] }
			end

			Training::Skill.transaction do
				a_skills.each do |attrs|
					skill = Training::Skill.fetch(attrs)
					if attrs[:_destroy] == "1"
						# Safely remove from association (triggers callbacks if dependent: :destroy is set)
						self.skills.destroy(skill) if self.skills.include?(skill)
					else
						concept = attrs[:concept].to_s.strip
						next if concept.blank? # ignore empty concepts
						skill = Training::Skill.create(concept:) unless skill
						self.skills << skill unless self.skills.include?(skill)
					end
				end
			end
		end

		# checks skills array received and manages adding/removing
		# from the drill collection - remove duplicates from list
		def check_steps(s_array)
			a_steps = Training::DraftStep.passed(s_array)

			Training::DraftStep.transaction do
				a_steps.each do |attrs|
					step =
						if attrs[:id].present?
							steps.find_by(order: attrs[:order])
						else
							steps.build
						end

					next unless step

					if attrs[:_destroy] == "1"
						step.destroy!
						next
					end

					updates = {
						order:       attrs[:order],
						explanation: attrs[:explanation]
					}
					updates[:svgdata] = attrs[:svgdata] if attrs.key?(:svgdata)
					updates[:diagram] = attrs[:diagram] if attrs.key?(:diagram)

					step.assign_attributes(updates)
					step.save!
				end

				steps.order(:order).each.with_index(1) do |step, index|
					step.update_column(:order, index) unless step.order == index
				end
			end
		end

		# checks targets_attributes array received and manages adding/removing
		# from the target collection - remove duplicates from list # rubocop:disable Layout/CommentIndentation
		def check_targets(target_params)
			@modified ||= Training::DraftDrillTarget.synchronize_from_params(
				collection: drill_targets,
				params: target_params
			) do |record|
				record.draft_drill = self
			end
		end

		# copy all children from source to destination
		def copy_children!(src, dest)
			copy_playbook!(src, dest)
			copy_skills!(src, dest)
			copy_collection!(src.steps, dest.steps, link: dest.draft?)
			copy_collection!(src.drill_targets, dest.drill_targets, link: dest.draft?)
		end

		def copy_playbook!(src, dest)
			if src.playbook.attached?
				dest.playbook.attach(src.playbook.blob)
			elsif dest.playbook.attached?
				dest.playbook.purge
			end
		end

		def copy_skills!(src, dest)
			dest.skills = src.skills
		end

		# Shared ordering source — the only thing the two public builders
		# above have in common.
		def next_step_order
				(steps.map(&:order).compact.max || 0) + 1
		end
end
