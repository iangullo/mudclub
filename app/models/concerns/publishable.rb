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
# app/models/concerns/publishable.rb
#
# Declares that a class is to be used for Draft editions
# and can be published once completed
# ================================================
module Publishable
	extend ActiveSupport::Concern
	include Synchronizable

	# -------------------------------------------------------------------------
	# Ensure loading of...
	# -------------------------------------------------------------------------
	included do
		self.inheritance_column = "not_sti"

		published_type = name.to_s.delete_prefix("Draft")
		if published_type.empty?
			raise ArgumentError, "Publishable included in unnamed class — cannot infer :published class"
		end

		belongs_to :published, class_name: published_type, optional: true
	end

	# -------------------------------------------------------------------------
	# Public API
	# -------------------------------------------------------------------------

	class_methods do
		# build a new draft object
		def build_from!(source, author: nil)
			draft = new(published: source)
			draft.author = author if author && draft.respond_to?(:author=)
			draft.copy_from!(source)
			draft.save!
			draft
		end
	end

	# Status accessors
	def new_publication?  = published.blank?
	def ready_for_commit? = valid?
	def published?        = published.present?

	# Commit to published a Draft of an object
	def publish!
		raise ActiveRecord::RecordInvalid.new(self) unless ready_for_commit?

		ActiveRecord::Base.transaction do
			target = published || published_class.new.tap { |obj| self.published = obj }

			copy_to!(target)
			target.save!
			self.published = target
			save! if changed?
			target
		end
	end
end
