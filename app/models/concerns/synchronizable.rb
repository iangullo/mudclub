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
# app/models/concerns/synchronizable.rb
#
# Declares that an object can synchronize its data with
# another of a different (published) class
# ================================================
module Synchronizable
	extend ActiveSupport::Concern

	# -------------------------------------------------------------------------
	# Public API
	# -------------------------------------------------------------------------
	class_methods do
		def published_class = name.delete_prefix("Draft").constantize
	end

	# Instance-level convenience mirror of the class method.
	def published_class = self.class.published_class

	def copy_from!(source)
		raise ArgumentError, "source needs to be a #{published_class}" unless source.is_a?(published_class)
		copy!(source, self)
	end

	def copy_to!(destination)
		raise ArgumentError, "destination needs to be a #{published_class}" unless destination.is_a?(published_class)
		copy!(self, destination)
	end

	private
		# symmetrical copy abstraction
		def copy!(source, destination)
			copy_attributes!(source, destination)
			copy_children!(source, destination)
			link_objects!(source, destination)

			[ source, destination ].each { |obj| obj.save! }

			destination
		end

		# Copy ordinary ActiveRecord attributes.
		def copy_attributes!(source, destination)
			attrs = source.attributes.slice(
				*(source.attribute_names & destination.attribute_names)
			)

			attrs.except!("id", "created_at", "updated_at")

			destination.assign_attributes(attrs)
		end

		# should be overriden by any Synchronizable class
		# to specify the right flow
		def copy_children!(source, destination)
		end

		# return nil unless object is a draft
		def draft_object(object)
			object if object.respond_to?(:draft?) && object.draft?
		end

		# ensure published link is properly established for drafts
		def link_objects!(source, destination)
			return unless source && destination
			return if source.destroyed? || destination.destroyed?

			if (draft = draft_object(source))
				draft.published = destination
			elsif (draft = draft_object(destination))
				draft.published = source
			end
		end
end
