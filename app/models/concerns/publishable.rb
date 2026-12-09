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
# ================================================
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
			draft.copy_from!(source)
			if author && draft.respond_to?(:author=) && draft.author.blank?
				draft.author = author
			end
			draft.save!
			draft
		end
	end

	# Status accessors
	def canonical?        = false
	def draft?            = true
	def new_publication?  = published.blank?
	def published?        = published.present?
	def ready_for_commit?
		return false if respond_to?(:identified?) && !identified?
		publication_candidate.valid?
	end

	# Commit to published a Draft of an object
	def publish!
		ActiveRecord::Base.transaction do
			target = publication_candidate
			raise ActiveRecord::RecordInvalid.new(target) unless target.valid?

			target.save!
			unless canonical?
				self.published = target
				save!
			end

			target
		end
	end

	# Discard a useless draft
	def discard!
		destroy!
	end

	def workspace_helper(action)
	  "#{action}_#{published_class.model_name.route_key}_path"
	end

	private
		# uniform way to synchronize collections from source to destination
		def copy_collection!(source_scope, destination_scope, link: false)
			kept = []
			destination_scope.load

			source_scope.reject(&:destroyed?).each do |src|
				dest = find_matching_child(src, destination_scope)
				src.draft? ? src.copy_to!(dest, save: false) :
										 dest.copy_from!(src, save: false)

				dest.published = src if link && dest.respond_to?(:published=)

				kept << dest
			end

			# purge deleted children
			destination_scope.each do |child|
				child.destroy unless kept.include?(child)
			end

			kept.each(&:save!)
		end

		# Uniform convenience method to seek the correct
		# child to be included in a copy_collection! method
		def find_matching_child(src, destination_scope)
			child = src.draft? ?
				destination_scope.find_by(id: src.published_id) :
				destination_scope.find_by(published: src)
			child || destination_scope.build
		end

		def publication_candidate
			target = published || published_class.new
			copy_to!(target, save: false)
			target
		end
end
