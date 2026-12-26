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

# app/helpers/application_helper.rb
# ================================================
# Common View helpers
# ================================================
module ApplicationHelper
	#-------------------------------------
	# Field Item wrappers for helpers/views
	#-------------------------------------

	# return definition of copyright field
	def copyright_item
		{ kind: :string, value: raw("&copy; 2025 iangullo@gmail.com"), align: "right", class: "text-xs text-gray-500" }
	end

	# wrapper to retrieve UI::Item hash builders
	def item = UI::Item

	#-------------------------------------
	# General helpers for all views
	#-------------------------------------

	# return an html bulletized string from info
	def bulletize(info, indent: 1)
		bull = ""
		1.upto(indent) { bull += "&nbsp;&nbsp;" }
		bull += "&bull;&nbsp;"
		raw(bull + info)
	end

	# return device type
	def device
		agent = request.user_agent
		return "tablet" if agent =~ /(tablet|ipad)|(android(?!.*mobile))/i
		return "mobile" if agent =~ /Mobile/
		"desktop"
	end

	# standardised message wrapper
	def flash_message(message, kind = :info)
		{ message:, kind: }
	end

	def normal_hash(value, **opts)
		{ kind: :normal, value:, **opts }.compact
	end

	# iconize an svg
	def svgicon(icon_name, options = {})
		file = File.read(Rails.root.join("app", "assets", "images", "#{icon_name}.svg"))
		doc = Nokogiri::HTML::DocumentFragment.parse file
		svg = doc.at_css "svg"

		options.each { |attr, value| svg[attr.to_s] = value }

		doc.to_html.html_safe
	end

	# prepare SVG symbol hash from the received fields
	def symbol_hash(concept, **options)
		UI.symbol_hash(concept, **options)
	end
end
