# MudClub - The open source Rails platform to manage amateur sports clubs.
# Copyright (C) 2026 Iván González Angullo
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the Affero GNU General Public License as published
# by the Free Software Foundation, either version 3 of the License, or any
# later version.
#
# frozen_string_literal: true

#
# Catalog::Base
#
# Base class for all immutable MudClub catalogs.
#
# Catalogs expose immutable Catalog::Entry objects together with querying,
# localisation and Rails enum compatibility.
#
class Catalog::Base
	include Enumerable
	include Localizable

	class_attribute :catalog_domain, instance_accessor: false, default: nil

	class << self
		extend Enumerable

		# ------------------------------------------------------------------------
		# Repository
		# ------------------------------------------------------------------------
		def domain(scope)
			self.catalog_domain = scope
		end

		def inherit_domain!(scope)
			constants(false).each do |cname|
				klass = const_get(cname)
				klass.domain(scope) if klass.is_a?(Class) && klass < Catalog::Base
			end
		end

		def catalog
			merged_catalog
		end

		def empty?
			size.zero?
		end

		def entries
			ensure_built!
			@entries
		end

		def first
			ensure_built!
			@values.first
		end

		def keys
			ensure_built!
			@keys
		end

		def size
			ensure_built!
			@entries.size
		end

		def values
			ensure_built!
			@values
		end

		def last
			ensure_built!
			@values.last
		end

		# --------------------------------------------------------------------------
		# Normalize an external value into a canonical catalog key.
		# --------------------------------------------------------------------------
		#
		# Examples
		#
		#   normalize(:athlete)         # => :athlete
		#   normalize("athlete")       # => :athlete
		#   normalize("Board Member")  # => :board_member
		#   normalize(nil)              # => nil
		# N.B. removed singularization. Add - if needed - in specific Catalogs
		def normalize(value)
			value
				&.to_s
				&.parameterize(separator: "_")
				&.to_sym
		end

		# Rails enum compatibility.
		def enum
			ensure_built!
			@enum
		end

		# Reverse lookup.
		def entry(id)
			ensure_built!
			@entries_by_id.fetch(id)
		end

		def key(id)
			ensure_built!
			@keys_by_id.fetch(id)
		end

		def id(key)
			resolve(key).id
		end

		# ------------------------------------------------------------------------
		# Lookup
		# ------------------------------------------------------------------------
		def [](key)
			fetch(key)
		end

		def fetch(key)
			ensure_built!
			@entries.fetch(normalize(key))
		end

		def include?(key)
			ensure_built!
			@entries.key?(normalize(key))
		end

		# Returns the canonical entry.
		def resolve(key)
			entry = fetch(key)

			entry = fetch(entry.alias_of) while entry.alias?

			entry
		end

		# Enumerable
		def each(&block)
			ensure_built!
			@values.each(&block)
		end

		# ------------------------------------------------------------------------
		# Queries
		# ------------------------------------------------------------------------
		def where(include_deprecated: false, **criteria)
			ensure_built!

			criteria[:deprecated] = nil if !include_deprecated && !criteria.key?(:deprecated)

			@values.select do |entry|
				criteria.all? do |attribute, expected|
					matches_attribute?(entry[attribute], expected)
				end
			end
		end

		def canonical(...)
			where(...).select(&:canonical?)
		end

		def find_by(...)
			where(...).first
		end

		def option_list(**criteria)
			where(**criteria).map do |entry|
				[ val(entry.key), entry.key ]
			end
		end

		def options(**criteria)
			where(**criteria).map do |entry|
				{ id: entry.key, name: val(entry.key) }
			end
		end

		# ------------------------------------------------------------------------
		# Localizable
		# ------------------------------------------------------------------------
		def i18n_scope
			@i18n_scope ||= begin
				raise NotImplementedError, "#{name} has no catalog domain" if catalog_domain.nil?
				"#{catalog_domain}.#{name.demodulize.underscore}"
			end
		end

		def i18n_candidate_scopes
			[ i18n_scope ] + inherited_i18n_scopes
		end

		def i18n_key_scope
			i18n_members_scope
		end

		def i18n_members_scope
			:values
		end

		private

			def build!
				raw = catalog

				@entries =
					raw.each_with_object({}) do |(key, metadata), hash|
						hash[key.to_sym] =
							Catalog::Entry.new(
								catalog: self,
								key: key,
								attributes: metadata.deep_dup
							)
					end.freeze

				@keys = @entries.keys.freeze

				@values =
					@entries.values.sort.freeze

				@enum =
					@entries
						.reject { |_k, e| e.alias? }
						.transform_values { |e| e.metadata[:id] }
						.freeze

				@entries_by_id =
					@entries
						.reject { |_k, e| e.alias? }
						.each_with_object({}) do |(_, entry), hash|
							hash[entry.id] = entry
						end
						.freeze

				@keys_by_id =
					@entries
						.reject { |_k, e| e.alias? }
						.each_with_object({}) do |(key, entry), hash|
							raise ArgumentError,
										"Duplicate catalog id #{entry.id}" if hash.key?(entry.id)

							hash[entry.id] = key
						end
						.freeze
			end

			def built?
				defined?(@entries)
			end

			def ensure_built!
				build! unless built?
			end

			def inherited_i18n_scopes
				parent = superclass
				return [] unless parent.respond_to?(:i18n_candidate_scopes) &&
												parent < Catalog::Base
				parent.i18n_candidate_scopes
			end

			def local_catalog
				const_defined?(:CATALOG) ? const_get(:CATALOG) : {}
			end

			def merged_catalog
				parent =
					if superclass < Catalog::Base
						superclass.send(:merged_catalog)
					else
						{}
					end

				parent.deep_merge(local_catalog)
			end

			def matches_attribute?(actual, expected)
				if expected.is_a?(Array) && actual.is_a?(Array)
					(expected.map(&:to_sym) & actual.map(&:to_sym)).any?
				elsif expected.is_a?(Array)
					expected.map(&:to_sym).include?(actual.to_sym)
				elsif actual.is_a?(Array)
					actual.map(&:to_sym).include?(expected.to_sym)
				else
					actual == expected
				end
			end
	end
end
