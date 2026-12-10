# MudClub - The open source Rails platform to manage amateur sports clubs.
# Copyright (C) 2026 Iván González Angullo
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the Affero GNU General Public License as published
# by the Free Software Foundation, either version 3 of the License, or any
# later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program. If not, see <https://www.gnu.org/licenses/>.
#
# contact email - iangullo@gmail.com.
#
# frozen_string_literal: true

#
# Catalog::Entry
#
# Immutable value object representing a single entry of a Catalog.
#
# Entries expose their metadata through dynamically generated readers
# and boolean predicates while delegating all localisation to their
# owning catalog.
#
class Catalog::Entry
	include Comparable

	attr_reader :catalog, :key

	def initialize(catalog:, key:, attributes:)
		@catalog = catalog
		@key = key.to_sym
		@metadata = attributes.deep_symbolize_keys.freeze

		freeze
	end

	# --------------------------------------------------------------------------
	# Metadata
	# --------------------------------------------------------------------------

	def id
		alias? ? catalog.resolve(key).id : @metadata[:id]
	end

	def metadata
		@metadata
	end

	alias to_h metadata

	def [](attribute)
		@metadata[attribute.to_sym]
	end

	def fetch(attribute, default = nil, &block)
		@metadata.fetch(attribute.to_sym, default, &block)
	end

	def key?(attribute)
		@metadata.key?(attribute.to_sym)
	end
	alias include? key?

	def attribute(name)
		@metadata[name.to_sym]
	end

	# Unknown attributes (readers and predicates) resolve to nil — missing
	# metadata is not an error for this value object. Use `key?/include?` or
	# `respond_to?` when the caller needs to distinguish "absent" from "nil".
	def method_missing(name, *)
		if name.end_with?("?")
			attr = name.to_s.delete_suffix("?").to_sym
			return !!@metadata[attr] if @metadata.key?(attr)
		end
		@metadata.key?(name.to_sym) ? attribute(name) : nil
	end

	def respond_to_missing?(name, *)
		(name.end_with?("?") && @metadata.key?(name.to_s.delete_suffix("?").to_sym)) ||
			@metadata.key?(name.to_sym) || super
	end

	# --------------------------------------------------------------------------
	# Localization
	# --------------------------------------------------------------------------

	def label
		catalog.val(key)
	end

	def short
		catalog.val(key, :short)
	end

	def hint
		catalog.hint(key)
	end

	def description
		catalog.description(key)
	end

	# --------------------------------------------------------------------------
	# Helpers
	# --------------------------------------------------------------------------

	def aliases         = Array(self[:aliases])
	def alias?          = include?(:alias_of)
	def canonical?      = !alias?
	def deprecated      = !!self[:deprecated]
	alias deprecated? deprecated

	def dig(*keys)      = @metadata.dig(*keys)
	def specialization? = include?(:specialization)
	def tags            = Array(self[:tags])
	def to_s            = key
	def to_sym          = key

	# --------------------------------------------------------------------------
	# Comparable
	# --------------------------------------------------------------------------

	def <=>(other)
		id <=> other.id
	end

	def inspect
		"#<#{self.class.name} #{catalog.name.demodulize}[#{key}]>"
	end

	def ==(other)
		other.is_a?(self.class) &&
			catalog == other.catalog &&
			key == other.key
	end

	alias eql? ==

	def hash
		[ catalog, key ].hash
	end
end
