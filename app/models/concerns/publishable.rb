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

	# -------------------------------------------------------------------------
	# Ensure loading of...
	# -------------------------------------------------------------------------
	included do
		self.inheritance_column = "not_sti"

		canonical = [
			name.deconstantize,
			name.demodulize.delete_prefix("Draft")
		].reject(&:blank?).join("::")

		belongs_to :published,
							class_name: canonical,
							optional: true
	end

	#-------------------------------------
	# Additional concerns to include
	#-------------------------------------
	include DomainEntity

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

		def published_class_name
			"#{name.deconstantize}::#{name.demodulize.delete_prefix("Draft")}"
		end

		def published_class = published_class_name.constantize
	end

	# Instance-level convenience mirror of the class method.
	def published_class = self.class.published_class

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

	# -------------------------------------------------------------------------
	# Publishing support
	# -------------------------------------------------------------------------
	def copy_from!(source, save: true)
		raise ArgumentError, "source needs to be a #{published_class}" unless source.is_a?(published_class)
		copy!(source, self, save:)
	end

	def copy_to!(destination, save: true)
		raise ArgumentError, "destination needs to be a #{published_class}" unless destination.is_a?(published_class)
		copy!(self, destination, save:)
	end

	private
		# symmetrical copy abstraction
		def copy!(source, destination, save: true)
			copy_attributes!(source, destination)
			copy_associations!(source, destination)
			copy_children!(source, destination)

			destination.save! if save

			destination
		end

		def copy_associations!(source, destination)
			source.class.reflect_on_all_associations(:belongs_to).each do |assoc|
				next unless destination.respond_to?("#{assoc.name}=")

				destination.public_send(
					"#{assoc.name}=",
					source.public_send(assoc.name)
				)
			end
		end

		# Copy ordinary ActiveRecord attributes.
		def copy_attributes!(source, destination)
			attrs = source.attributes.slice(
				*(source.attribute_names & destination.attribute_names)
			)

			attrs.except!(
				*source.class.identity_attributes,
				*foreign_key_attributes(source)
			)

			destination.assign_attributes(attrs)
		end

		# should be overriden by any Synchronizable class
		# to specify the right flow
		def copy_children!(source, destination)
		end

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

		# return nil unless object is a draft
		def draft_object(object)
			object if object.respond_to?(:draft?) && object.draft?
		end

		# Uniform convenience method to seek the correct
		# child to be included in a copy_collection! method
		def find_matching_child(src, destination_scope)
			child = src.draft? ?
				destination_scope.find_by(id: src.published_id) :
				destination_scope.find_by(published: src)
			child || destination_scope.build
		end

		def foreign_key_attributes(record)
			record.class.reflect_on_all_associations
				.select { |a| a.macro == :belongs_to }
				.map { |a| a.foreign_key.to_s }
		end

		def publication_candidate
			target = published || published_class.new
			copy_to!(target, save: false)
			target
		end
end
