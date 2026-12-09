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
# ================================================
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

			attrs.except!("id", "created_at", "updated_at", *foreign_key_attributes(source))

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

		def foreign_key_attributes(record)
			record.class.reflect_on_all_associations
				.select { |a| a.macro == :belongs_to }
				.map { |a| a.foreign_key.to_s }
		end
end
