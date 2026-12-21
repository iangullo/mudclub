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
# frozen_string_literal: true

# app/models/core/ui.rb
# ================================================
# Common abstratciotns for shared UI labels and
# standardised ViewComponent definition hashes.
# ================================================
module UI
	CONCEPTS = {
		Action:    :actions,
		Boolean:   :values,
		Color:     :values,
		Field:     :fields,
		Locale:    :values,
		Message:   :messages,
		Question:  :questions,
		Selection: :values,
		Setting:   :fields,
		Status:    :values
	}.freeze

	#-------------------------------------
	# General API for UI access
	#-------------------------------------
	class Base
		include Localizable
	end

	def self.const_missing(name)
		return super unless CONCEPTS.key?(name)

		default_scope = CONCEPTS[name]
		concept_key   = name.to_s.underscore

		klass = Class.new(Base) do
			localized_as :shared, concept_key
			key_scope default_scope
		end

		const_set(name, klass)
	end

	def header_start(icon:, title:, subtitle: nil, size: nil, rows: nil, cols: nil, css: nil, form: nil)
		img = { size:, rows:, class: css }.compact
		if form
			img[:kind]  = :image_box
			img[:key]   = :avatar
			img[:value] = icon
		else
			img[:kind] = :header_icon
			icon.is_a?(Hash) ? img[:symbol] = icon : img[:icon] = icon
		end
		res  = [ [ img, { kind: :title, value: title, cols: }.compact ] ]
		res << [ Item.subtitle(subtitle, cols:) ] if subtitle
		res
	end

	def hidden_input_definitions(attrs, prefix: nil)
		fields = []

		attrs.each do |key, value|
			next if %w[authenticity_token button].include?(key.to_s)

			c_key = prefix ? "#{prefix}][#{key}" : key.to_s

			if value.is_a?(Hash) || value.is_a?(ActionController::Parameters)
				fields.concat(hidden_input_definitions(value, prefix: c_key))
			elsif value.is_a?(Array)
				value.each do |item|
					if item.is_a?(Hash) || item.is_a?(ActionController::Parameters)
						fields.concat(hidden_input_definitions(item, prefix: "#{c_key}][]"))
					else
						fields << Item.hidden_input("#{c_key}][]", item)
					end
				end
			else
				fields << Item.hidden_input(c_key, value)
			end
		end

		fields
	end

	def symbol_hash(concept, **options)
		options[:type] ||= :icon
		{ concept:, options: }
	end

	module_function :header_start, :hidden_input_definitions, :symbol_hash

	#-------------------------------------
	# Reusable ViewComponent item definition hash wrappers
	#-------------------------------------
	module Item
		module_function

		#-------------------------------------
		# UI buttons
		#-------------------------------------
		def button(button, **opts)
			field(kind: :button, button:, **opts)
		end

		def dropdown(button, **opts)
			field(kind: :dropdown, button:, **opts)
		end

		def pdf_button(url)
			button(
				{ kind: :link, symbol: UI.symbol_hash(:pdf, size: "20x20"), url: },
				align: :center
			)
		end

		def radio_button(key:, value:, checked: false, **opts)
			{ kind: :radio_button, key:, value:, checked:, **opts }.compact
		end

		def upload_button(key, label, value = nil, symbol: nil, **f_opts)
			{ kind: :upload, label:, key:, value:, symbol:, **f_opts }.compact
		end

		#-------------------------------------
		# TableComponent item definitions
		#-------------------------------------

		def normal_cell(value, **opts)
			opts[:align] ||= :center
			opts[:class] ||= "text-center border p-1"
			{ kind: :normal, value:, **opts }.compact
		end

		def side_cell(value, **opts)
			opts[:align] ||= :left
			{ kind: :side_cell, value:, **opts }.compact
		end

		def top_cell(value, **opts)
			opts[:align] ||= :center
			{ kind: :top_cell, value:, **opts }.compact
		end

		def table(**options)
			options[:kind] ||= :table
			options
		end

		#-------------------------------------
		# Common Regular FieldItemComponents
		#-------------------------------------

		# Generic component builder. Use this for one-off cell kinds that
		# don't deserve a dedicated method (radio_button, text_box, accordion,
		# rich_text_area, steps, ...). Prefer the specific builders
		# (normal_cell, side_cell, top_cell, gap, number_box, hidden_input,
		# symbol, button, label, string, subtitle) for common kinds.
		def field(kind:, value: nil, **opts)
			{ kind:, value:, **opts }.compact
		end

		def gap(size = nil, **opts)
			field(kind: :gap, size:, **opts)
		end

		def gap_row(size: 1, cols: 1, class: "text-xs")
			[ { kind: :gap, size:, cols:, class: }.compact ]
		end

		def hidden_input(key, value = nil, **opts)
			field(kind: :hidden, key:, value:, **opts)
		end

		def icon(source, **opts)
			return symbol(source[:symbol], source.except(:symbol), **opts) if source.is_a?(Hash) && source.key?(:symbol)

			opts[:class] = iclass if (iclass = opts.delete(:iclass)).present?
			field(kind: :icon, icon: source, **opts)
		end

		def label(value, **opts)
			field(kind: :label, value:, **opts)
		end

		def number_box(key:, value:, min: 0, max: 200, size: 1, **opts)
			opts[:align] ||= :center
			field(kind: :number_box, key:, value:, min:, max:, size:, **opts)
		end

		def select_collection(key:, options:, value: nil, **opts)
			{ kind: :select_collection, key:, options:, value:, **opts }.compact
		end

		def string(value, **opts)
			field(kind: :string, value:, **opts)
		end

		def subtitle(value, **opts)
			field(kind: :subtitle, value:, **opts)
		end

		# standardised symbol field definitions.
		# f_opts: expects field options align:, cols:, rows:, class:
		# s_opts are options for the symbol itself (namespace and such)
		def symbol(concept, s_opts = {}, **f_opts)
			field(kind: :symbol, symbol: UI.symbol_hash(concept, **s_opts), **f_opts)
		end

		def text_box(key:, value: nil, placeholder: nil, size: nil, **opts)
			{ kind: :text_box, key:, value:, placeholder:, size:, **opts }.compact
		end
	end
end
