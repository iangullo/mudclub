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
# app/models/concerns/drill_target_like.rb
# Shared behaviour for DrillTarget-related models
# ================================================
module DrillTargetLike
	extend ActiveSupport::Concern

	# -------------------------------------------------------------------------
	# Ensure loading of...
	# -------------------------------------------------------------------------
	included do
		localized_as "training.drill_target"
		self.inheritance_column = "not_sti"
		belongs_to :target
		accepts_nested_attributes_for :target, reject_if: :all_blank
	end

	# -------------------------------------------------------------------------
	# Public API
	# -------------------------------------------------------------------------
	def to_s
		prefix = priority.present? && priority > 0 ? "(#{priority}) " : ""
		"#{prefix}#{target&.concept}"
	end

	class_methods do
		def fetch(f_object)
			res = f_object[:id].present? && f_object[:id].to_i > 0 ? find(f_object[:id]) : new
			t   = f_object[:target_attributes] || {}

			tgt = Target.fetch(t[:id], t[:concept], t[:focus], t[:aspect]) || Target.new
			tgt.concept = t[:concept]&.strip
			tgt.focus   = t[:focus].to_s.length == 1 ? t[:focus].to_i : t[:focus].to_sym if t[:focus].present?
			tgt.aspect  = t[:aspect].to_s.length == 1 ? t[:aspect].to_i : t[:aspect].to_sym if t[:aspect].present?

			res.target   = tgt
			res.priority = f_object[:priority].to_i
			res
		end
	end
end
