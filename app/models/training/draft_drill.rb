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
#
# Store Draft copy of a Drill to support clean editing sandbox
# before edition is committed.
# ================================================
class DraftDrill < ApplicationRecord
	#-------------------------------------
	# Draft Class relationship hooks
	#-------------------------------------
	has_and_belongs_to_many :skills, join_table: :draft_drills_skills
	has_many :drill_targets, class_name: "DraftDrillTarget", inverse_of: :draft_drill, dependent: :destroy
	has_many :targets, through: :drill_targets
	has_many :steps, class_name: "DraftStep", inverse_of: :draft_drill, dependent: :destroy

	#-------------------------------------
	# Included Modules
	#-------------------------------------
	include DrillLike
	include Publishable

	#-------------------------------------
	# Public API
	#-------------------------------------
	# required for nested for building of new steps
	def build_blank_step
		next_order = (steps.map(&:order).compact.max || 0) + 1
		steps.build(order: next_order)
	end

	# build new @draft from raw input hash given by form submittal
	# return nil if unsuccessful
	# TODO: Transitional compatibility. Remove after nested forms
	#       are complete and working.
	def rebuild(f_data)
		self.name        = f_data[:name]
		self.description = f_data[:description]
		self.material    = f_data[:material]
		self.author      = Person.find_by(id: f_data[:author_id]) || self.author
		self.court_mode  = f_data[:court_mode]
		cid              = DrillCategory.fetch(f_data[:category_id]&.strip)&.id
		self.category_id = cid || 0
		self.playbook    = f_data[:playbook]
		self.check_steps(f_data[:steps_attributes]) if f_data[:steps_attributes]
		self.check_skills(f_data[:skills_attributes]) if f_data[:skills_attributes]
		self.check_targets(f_data[:drill_targets_attributes]) if f_data[:drill_targets_attributes]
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

			Skill.transaction do
				a_skills.each do |attrs|
					skill = Skill.fetch(attrs)
					if attrs[:_destroy] == "1"
						# Safely remove from association (triggers callbacks if dependent: :destroy is set)
						self.skills.destroy(skill) if self.skills.include?(skill)
					else
						concept = attrs[:concept].to_s.strip
						next if concept.blank? # ignore empty concepts
						skill = Skill.create(concept:) unless skill
						self.skills << skill unless self.skills.include?(skill)
					end
				end
			end
		end

		# checks skills array received and manages adding/removing
		# from the drill collection - remove duplicates from list
		def check_steps(s_array)
			a_steps = Step.passed(s_array) # remove duplicates, your custom method

			Step.transaction do
				a_steps.each do |attrs|
					id = attrs[:id].to_i if attrs[:id].present?
					step = id ? Step.find_by(id: id) : nil

					if attrs[:_destroy] == "1"
						step&.destroy!
						next
					end

					# Find or build a step
					step ||= self.steps.build(order: attrs[:order].presence) if attrs[:order].presence
					step.diagram = attrs[:diagram].presence if attrs[:diagram].presence
					step.svgdata = attrs[:svgdata].presence if attrs[:svgdata].presence
					step.explanation = attrs[:explanation].presence
					step.save!	# unless step.persisted?
					self.steps << step unless self.steps.include?(step)
				end

				# Reorder steps sequentially
				self.steps.order(:order).each.with_index(1) do |step, index|
					step.update_column(:order, index) unless step.order == index
				end
			end
		end

		# checks targets_attributes array received and manages adding/removing
		# from the target collection - remove duplicates from list # rubocop:disable Layout/CommentIndentation
		def check_targets(t_array)
			a_targets = Target.passed(t_array) # deduplicated input

			DrillTarget.transaction do
				priority = 1

				a_targets.each do |t|
					target_id = t.dig(:target_attributes, :id)&.to_i
					destroy_flag = t[:_destroy] == "1"

					if destroy_flag && target_id.present?
						# Remove and destroy the drill_target link
						drill_target = drill_targets.find_by(target_id: target_id)
						drill_target&.destroy!
						next
					end

					# Skip empty or invalid entries
					next unless t.dig(:target_attributes, :concept).present?

					# Fetch or build drill_target (assuming `DrillTarget.fetch` finds or builds properly)
					drill_target = DrillTarget.fetch(t)
					drill_target.priority = priority
					drill_target.drill = self
					drill_target.save!

					priority += 1
				end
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
end
