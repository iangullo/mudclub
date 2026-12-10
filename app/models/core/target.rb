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

# app/models/training/target.rb
# ================================================
# Targets can be associated to different concepts:
# Teams, Events, Drills, maybe others in future.
# ================================================
class Target < ApplicationRecord
	localized_as "core.target"

	#-------------------------------------
	# Included concerns
	#-------------------------------------
	include DomainEntity

	#-------------------------------------
	# Class relationships
	#-------------------------------------
	has_many :team_targets
	has_many :teams, through: :team_targets
	has_many :drill_targets, class_name: "Training::DrillTarget"
	has_many :drills, class_name: "Training::Drill", through: :drill_targets
	has_many :event_targets, class_name: "Calendar::EventTarget"
	has_many :events, class_name: "Calendar::Event", through: :event_targets

	# -------------------------------------
	# Scopes
	# -------------------------------------
	self.inheritance_column = "not_sti"
	scope :orphans, lambda {
		left_outer_joins(:teams, :events, :drills)
		.where("(teams.id IS NULL OR teams.id = 0)")
		.where("(events.id IS NULL OR events.id = 0)")
		.where("(drills.id IS NULL OR drills.id = 0)")
		.distinct
	}
	pg_search_scope :search_by_concept,
		against: :concept,
		ignoring: :accents,
		using: { tsearch: { prefix: true } }

	# -------------------------------------
	# Target Enum definitions
	# -------------------------------------
	enum :aspect, %i[general individual collective strategy]
	enum :focus,	%i[physical offense defense]

	# -------------------------------------
	# General API
	# -------------------------------------

	# return array of aspect strings & values for select boxes
	def self.aspects
		res = Array.new
		val = [ :aspect, :values ]
		res << [ Target.t_path(*val, :general), 0 ]
		res << [ Target.t_path(*val, :individual), 1 ]
		res << [ Target.t_path(*val, :collective), 2 ]
	end

	# Search target matching. Returns either nil or a Target.
	#
	# Accepts either:
	#   fetch(id, concept, focus, aspect)
	# or
	#   fetch(id:, concept:, focus:, aspect:)
	def self.fetch(*args, **kwargs)
		if kwargs.present?
			id      = kwargs[:id]
			concept = kwargs[:concept]
			focus   = kwargs[:focus]
			aspect  = kwargs[:aspect]
		else
			id, concept, focus, aspect = args
		end

		res = id.present? ? find_by(id:) : nil

		if res.nil? && concept.present?
			res = search(concept, focus:, aspect:).first
		end

		res
	end

	# return array of kind strings & values for select boxes
	def self.kinds
		res = Array.new
		val = [ :focus, :values ]
		res << [ Target.t_path(*val, :physical), 0 ]
		res << [ Target.t_path(*val, :offense), 1 ]
		res << [ Target.t_path(*val, :defense), 2 ]
	end

	# return list of registered Targets ordered by concept
	def self.list(focus: nil, aspect: nil)
		res  = []
		Target.search(focus:, aspect:).order(:concept).each { |target|
			res << target.concept
		}

		res
	end

	# a list of passed targets fo bind to a related object
	def self.passed(t_array)
		a_targets = Array.new	# array to include only non-duplicates
		t_array.each do |t| # first pass
			if t[1][:_destroy]  # we must include to remove it
				a_targets << t[1]
			else
				a_targets << t[1] unless a_targets.detect { |a| a[:target_attributes][:concept] == t[1][:target_attributes][:concept].strip }
			end
		end
		a_targets
	end

	def self.search(concept = nil, focus: nil, aspect: nil)
		if concept.present?
			res = Target.search_by_concept(concept&.strip)
		else
			res = Target.all
		end
		res = res.where(focus: focus.length == 1 ? focus.to_i : focus.to_sym)     if focus.present?
		res = res.where(aspect: aspect.length == 1 ? aspect.to_i : aspect.to_sym) if aspect.present?

		res
	end
end
