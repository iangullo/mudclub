# MudClub - Simple Rails app to manage a team sports club.
# Copyright (C) 2025  Iván González Angullo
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

# app/models/training/skill.rb
# ================================================
# Skill metadata for Drills
# ================================================
class Training::Skill < ApplicationRecord
	self.table_name = "skills"
	localized_as "training.skill"

	#-------------------------------------
	# Class relationships
	#-------------------------------------
	self.inheritance_column = "not_sti"
	has_and_belongs_to_many :drills, class_name: "Training::Drill", join_table: :drills_skills
	has_and_belongs_to_many :draft_drills, class_name: "Training::DraftDrill", join_table: "draft_drills_skills"
	scope :real,		-> { where("id>0").order(:concept) }
	scope :orphans, -> { left_outer_joins(:drills).where("drills.id IS NULL OR drills.id = 0") }
	pg_search_scope :search,
		against: :concept,
		ignoring: :accents,
		using: { tsearch: { prefix: true } }

	# -------------------------------------
	# General API
	# -------------------------------------

	def to_s
		self.concept
	end

	# Takes the input received from a skill_form (f_object)
	# and either reads or returns nil
	def self.fetch(f_object)
		res = (f_object[:id] and f_object[:id].to_i>0) ?
			Training::Skill.find_by(id: f_object[:id]) :
			Training::Skill.search(f_object[:concept].strip).first
		res
	end

	# return an array with all available Skill names
	def self.list
		res  = []
		Training::Skill.real.order(:concept).each { |skill| res << skill.concept }
		res
	end
end
