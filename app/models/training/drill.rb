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

# app/models/training/drill.rb
# ================================================
# Training drills or plays
# ================================================
class Training::Drill < ApplicationRecord
	self.table_name = "drills"
	FILTER_PARAMS = %i[name category_id season_id skill column direction].freeze
	before_destroy :unlink

	# temporary until coach model is deleted
	before_validation :assign_legacy_coach

	#-------------------------------------
	# Published Class relationship hooks
	#-------------------------------------
	has_paper_trail on: [ :create, :update ]

	# legacy — kept so old code paths still resolve during transition
	belongs_to :coach, optional: :true

	has_and_belongs_to_many :skills, class_name: "Training::Skill", join_table: :drills_skills
	has_many :drill_targets, class_name: "Training::DrillTarget", dependent: :destroy
	has_many :steps, class_name: "Training::Step", dependent: :destroy
	has_many :tasks, class_name: "Training::Task", dependent: :destroy

	#-------------------------------------
	# Included Modules
	#-------------------------------------
	include Training::Concerns::DrillLike
	include Draftable
	include ShortenedModelName

	#-------------------------------------
	# Data validation
	#-------------------------------------
	validates :sport, :category, :name, presence: true

	#-------------------------------------
	# Scopes
	#-------------------------------------
	scope :real,			-> { where("id>0") }
	scope :by_name,		->(name) { name.present? ? search_by_name(name) : all }
	scope :by_kind,		->(kind) { filter_by_id(:category_id, kind) }
	scope :by_season, ->(season) {
		return all unless season.is_a?(Season)
		where(updated_at: season.start_date..season.end_date).distinct
	}

	scope :by_skill,	->(skill) {
		return all unless skill.is_a?(Training::Skill)
		where(id: Training::Drill.joins(:skills)
			.merge(Training::Skill.search(skill)).pluck(:id)).distinct
	}

	pg_search_scope :search_by_name,
		against: [ :name, :description ],
		ignoring: :accents,
		using: { tsearch: { prefix: true } }

	#-------------------------------------
	# Public API - filtering
	# (rest of API is in DrillLike)
	#-------------------------------------

	# Apply a Filter to Drills using params received from a controller.
	def self.filter(filters)
		if filters.present?
			name   = filters["name"]&.presence
			kind   = filters["category_id"]&.to_i
			skill  = filters["skill"]&.presence
			season = Season.find(filters["season_id"]&.presence) if filters["season_id"]&.present?
			if name || kind || skill || season
				res = Training::Drill.by_name(name)
														.by_kind(kind)
														.by_skill(skill)
														.by_season(season)
				filters["column"] ? res.order("#{filters['column']} #{filters['direction']}") : res.order(:name)
			else
				res = Training::Drill.none
			end
		else
			res = Training::Drill.all
		end
		res
	end

	# search all drills for specific subsets
	def self.search(search = nil)
		if search.present?
			s_type = "name"
			res    = Training::Drill.all
			search.scan(/\S+/).each do |cad|
				case cad
				when "k" then s_type = "kind"
				when "s" then s_type = "skill"
				when "t" then s_type = "target"
				else
					case s_type
					when "kind"   then res = search_kind(res, cad)
					when "skill"  then res = search_skill(res, cad)
					when "target" then res = search_target(res, cad)
					when "name"   then res = search_name(res, cad)
					end
					s_type = "name"
				end
			end
		else
			res = Training::Drill.real
		end
		res.order(:category_id)
	end

	# filter drills by kind
	def self.search_kind(res = Training::Drill.all, s_k)
		res = res.where(category_id: Training::DrillCategory.search(s_k)).distinct
	end

	# filter by name/description
	def self.search_name(res = Training::Drill.all, s_n)
		res = res.search_by_name(s_n)
	end

	# filter drills by season
	def self.search_season(res = Training::Drill.all, s_s)
	  res.by_season(Season.search(s_s))
	end

	# filter for fundamentals
	def self.search_skill(res = Training::Drill.all, s_s)
		res = res.joins(:skills).where(skills: Training::Skill.search(s_s)).distinct
	end

	# filter for targets
	def self.search_target(res = Training::Drill.all, s_t)
		target = Training::Target.fetch(concept: s_t)

		return res unless target

		res.joins(:targets)
			.merge(Training::Target.where(id: target.id))
			.distinct
	end

	private
		def assign_legacy_coach
			self.coach_id = Coach.pick(:id) if coach_id.to_i.zero? && !Coach.exists?(id: 0)
		end

		# cleanup dependent teams, reassigning to 'dummy' category
		def unlink
			self.skills.delete_all
			self.playbook.purge if self.playbook.attached?
			UserAction.prune("/drills/#{self.id}")
		end
end
