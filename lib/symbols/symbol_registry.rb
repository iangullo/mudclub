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

# lib/symbols/symbol_registry.rb
# ================================================
# Serve SVG symbols to objects from the application
# ================================================
require "set"

class SymbolRegistry
	SPORT_ROOT = Rails.root.join("app/sports")
	ASSET_ROOT = Rails.root.join("app/assets/symbols")
	MISSING_SYMBOL_ID = "missing.default"

	def initialize(namespace)
		@namespace = namespace.to_s
		@fallbacks = fallbacks_for(@namespace)

		if discover_types.empty? && @fallbacks.empty?
			Rails.logger.warn "[SymbolRegistry] '#{@namespace}' has no SVG files and no fallbacks"
		end
	end

	# Iterate discovered types instead of config paths.
	def preload_namespace!
		discover_types.each do |type|
			doc = load_svg_for_namespace(@namespace, type)
			next unless doc

			doc.css("symbol[id]").each do |symbol|
				id = symbol["id"]
				next if self.class.symbol_cache[@namespace][id]

				resolve_use_tags(symbol, type: type, visited: Set.new)
				self.class.symbol_cache[@namespace][id] = symbol
			end
		end
	end

	# Fetch a symbol by concept/variant/type from the cache or file
	# Returns missing symbol if not found
	def find_symbol(concept, variant = "default", type: :icon)
		id = SymbolRegistry.symbol_id(concept, variant)

		# Try to find symbol in current namespace
		# Fallback to missing symbol if not found
		[ @namespace, *@fallbacks ].each do |ns|
				symbol = fetch_symbol(ns, id, type)
				return symbol if symbol
		end

		fetch_missing_symbol	# return placeholder missing_symbol
	end

	# Check if a symbol exists (doesn't use missing symbol fallback)
	def symbol_exists?(concept, variant = "default", type: :icon)
		id = SymbolRegistry.symbol_id(concept, variant)
		!!fetch_symbol(@namespace, id, type, check_only: true)
	end

	# Static caches: one for parsed SVGs, one for resolved symbols
	def self.doc_cache
		@doc_cache ||= Hash.new { |hash, ns| hash[ns] = {} }
	end

	def self.symbol_cache
		@symbol_cache ||= Hash.new { |hash, ns| hash[ns] = {} }
	end

	# Fetch a symbol directly using class-level API
	def self.fetch(namespace: "common", type: :icon, concept:, variant: "default")
		new(namespace).find_symbol(concept, variant, type:)
	end

	# Preload all namespaces defined in the config
	def self.preload_all!
		(ASSET_ROOT.children.select(&:directory?) + SPORT_ROOT.children.select(&:directory?))
			.map { |d| d.basename.to_s }
			.uniq
			.each { |ns| new(ns).preload_namespace! }
	end

	# Compose a symbol ID from concept and variant
	def self.symbol_id(concept, variant = "default")
		"#{concept}.#{variant}"
	end

	private

		# Create a default missing symbol as final fallback
		def create_default_missing_symbol
			doc = Nokogiri::XML::Document.new
			symbol = Nokogiri::XML::Node.new("symbol", doc)
			symbol["id"] = MISSING_SYMBOL_ID
			symbol["viewBox"] = "0 0 24 24"

			# Create a simple "missing" indicator (question mark in a circle)
			circle = Nokogiri::XML::Node.new("circle", doc)
			circle["cx"] = "12"
			circle["cy"] = "12"
			circle["r"] = "10"
			circle["stroke"] = "currentColor"
			circle["stroke-width"] = "2"
			circle["fill"] = "none"

			text = Nokogiri::XML::Node.new("text", doc)
			text["x"] = "12"
			text["y"] = "16"
			text["text-anchor"] = "middle"
			text["fill"] = "currentColor"
			text["font-size"] = "12"
			text["font-weight"] = "bold"
			text.content = "?"

			symbol.add_child(circle)
			symbol.add_child(text)

			# Cache the created symbol in common namespace
			self.class.symbol_cache["common"][MISSING_SYMBOL_ID] = symbol
			symbol
		end

		# Discover which types exist for this namespace (icon, object, court, ...)
		def discover_types
			files = [
				SPORT_ROOT.join(@namespace, "symbols").glob("*.svg"),
				ASSET_ROOT.join(@namespace).glob("*.svg")
			].flat_map(&:to_a)

			files.map { |p| p.basename(".svg").to_s }.uniq
		end

		# Derived from folder presence + namespace name.
		# common:   root, no fallback
		# sport:    shared tier, falls to common
		# <sport>:  any ns under app/sports/, falls to sport then common
		def fallbacks_for(ns)
			case ns
			when "common" then []
			when "sport"  then [ "common" ]
			else               sport?(ns) ? %w[ sport common ] : [ "common" ]
			end
		end

		# Fetch missing symbol (from common namespace by default)
		def fetch_missing_symbol
			fetch_symbol("common", MISSING_SYMBOL_ID, :icon) || create_default_missing_symbol
		end

		# Fetch a symbol from a specific namespace with optional check-only mode
		def fetch_symbol(namespace, id, type, check_only: false)
			# Check cache first
			return self.class.symbol_cache[namespace][id] if self.class.symbol_cache[namespace][id]

			# Load from file if not in cache
			doc = load_svg_for_namespace(namespace, type.to_s)
			symbol = doc&.at_css("symbol[id='#{id}']")

			if symbol && !check_only
				resolve_use_tags(symbol, type: type, visited: Set.new)
				self.class.symbol_cache[namespace][id] = symbol
			end

			symbol
		end

		# Conventional path resolution. Sports check app/sports/ first
		# (colocated with code), then fall through to shared assets.
		def load_svg_for_namespace(namespace, type)
			path = svg_path_for(namespace, type.to_s)
			return nil unless path

			self.class.doc_cache[namespace][path.to_s] ||= begin
				Nokogiri::XML(File.read(path), path.to_s)
			rescue StandardError => e
				Rails.logger.warn "Failed to load SVG file #{path}: #{e.message}"
				nil
			end
		end

		# Resolve <use> references recursively by inlining referenced symbols
		def resolve_use_tags(symbol, type:, visited:)
			return unless symbol

			symbol.css("use[href]").each do |use_tag|
				ref_id = use_tag["href"]&.sub(/^#/, "")
				next unless ref_id
				next if visited.include?(ref_id)

				visited.add(ref_id)
				referenced = fetch_symbol(@namespace, ref_id, type)

				if referenced
					resolve_use_tags(referenced, type: type, visited: visited)

					# Wrap in <g> with transform from <use>, if any
					group = Nokogiri::XML::Node.new("g", symbol.document)
					transform_attr = use_tag["transform"]
					group["transform"] = transform_attr if transform_attr

					# Also copy fill/stroke/class if you want to be thorough:
					%w[fill stroke class style].each do |attr|
						group[attr] = use_tag[attr] if use_tag[attr]
					end

					referenced.children.each do |child|
						group.add_child(child.dup)
					end
					use_tag.replace(group)
				end
			end
		end

		def sport?(ns)
			SPORT_ROOT.join(ns).directory?
		end

		def svg_path_for(namespace, type)
			filename = "#{type}.svg"
			[
				SPORT_ROOT.join(namespace, "symbols", filename),
				ASSET_ROOT.join(namespace, filename)
			].find(&:exist?)
		end

		# -- Utility methods for converting symbols to image data URLs --

		# Convert a Nokogiri <symbol> node into a standalone <svg> string and encode as data URL
		def self.image_data_url(symbol_node, width: 128, height: 128)
			return nil unless symbol_node.is_a?(Nokogiri::XML::Node)

			view_box = symbol_node["viewBox"] || "0 0 #{width} #{height}"

			svg_markup = <<~SVG
				<svg xmlns="http://www.w3.org/2000/svg"
						viewBox="#{view_box}"
						width="#{width}"
						height="#{height}"
						preserveAspectRatio="xMidYMid meet">
					#{symbol_node.children.to_xml}
				</svg>
			SVG

			encoded = Base64.strict_encode64(svg_markup.strip)
			"data:image/svg+xml;base64,#{encoded}"
		end

		# Fetch a symbol from the registry and return its encoded data URL
		def self.to_image_data(namespace: "common", type: :icon, concept:, variant: "default", width: 128, height: 128)
			symbol_node = fetch(namespace:, type:, concept:, variant:)
			image_data_url(symbol_node, width:, height:)
		end
end
