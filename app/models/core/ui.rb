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
# frozen_string_literal: true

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

	# Reusable ViewComponent item definition hash wrappers
	module Item
		module_function

		def button(button, **opts)
			field(kind: :button, button:, **opts)
		end

		def dropdown(button, **opts)
			field(kind: :dropdown, button:, **opts)
		end

		def field(kind:, key: nil, value: nil, **opts)
			{ kind:, key:, value: }.compact.merge(opts)
		end

		def gap(size = nil, cols: nil, rows: nil)
			{ kind: :gap, size:, cols:, rows: }.compact
		end

		def gap_row(size: 1, cols: 1, css: "text-xs")
			[ { kind: :gap, size:, cols:, class: css }.compact ]
		end

		def hidden_input(key, value = nil, **opts)
			{ kind: :hidden, key:, value:, **opts }.compact
		end

		def icon(source, **opts)
			return symbol(source[:symbol], source.except(:symbol), **opts) if source.is_a?(Hash) && source.key?(:symbol)

			opts[:class] = iclass if (iclass = opts.delete(:iclass)).present?
			{ kind: :icon, icon: source, **opts }
		end

		def label(value, **opts)
			{ kind: :label, value:, **opts }
		end

		def number_box(key:, value:, min: 0, max: 200, size: 1, align: :center, **opts)
			{ kind: :number_box, key:, value:, min:, max:, size:, align:, **opts }
		end

		def side_cell(value, align: :left, cols: nil, **opts)
			{ kind: :side_cell, value:, align:, cols:, **opts }.compact
		end

		def string(value, align: nil, cols: nil, rows: nil, **opts)
			{ kind: :string, value:, align:, cols:, rows:, **opts }.compact
		end

		def subtitle(value, cols: nil, **opts)
			{ kind: :subtitle, value:, cols:, **opts }.compact
		end

		def symbol(concept, s_opts = {}, **f_opts)
			{ kind: :symbol, symbol: symbol_hash(concept, **s_opts), **f_opts }
		end

		def symbol_hash(concept, **options)
			options[:type] ||= :icon
			{ concept:, options: }
		end

		def table(**options)
			{ kind: :table, **options }
		end

		def top_cell(value, cols: nil, align: :center, rows: nil)
			{ kind: :top_cell, value:, cols:, align:, rows: }.compact
		end
	end
end
