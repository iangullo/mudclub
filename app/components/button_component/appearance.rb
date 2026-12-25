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

# app/components/button_component/appearance.rb
# ================================================
# ButtonComponent::Appearance - presentation layer
# ================================================
class ButtonComponent::Appearance
	STYLES = {
		action:     "bg-gray-100 text-gray-700 hover:bg-gray-300 hover:text-gray-700 focus:bg-gray-300 focus:text-gray-700 focus:ring-2 focus:border-gray-300",
		calendar:  {
			green:  { bg: "bg-green-300",  hover_bg: "hover:bg-green-700",  tooltip: "bg-green-700" },
			red:    { bg: "bg-red-300",    hover_bg: "hover:bg-red-700",    tooltip: "bg-red-700" },
			yellow: { bg: "bg-yellow-300", hover_bg: "hover:bg-yellow-700", tooltip: "bg-yellow-700" },
			blue:   { bg: "bg-blue-300",   hover_bg: "hover:bg-blue-700",   tooltip: "bg-blue-700" },
			gray:   { bg: "bg-gray-300",   hover_bg: "hover:bg-gray-700",   tooltip: "bg-gray-700" }
		},
		danger:     "hover:bg-red-200 text-red-700",
		menu:       "bg-blue-900 text-gray-200 hover:bg-blue-700 hover:text-white focus:bg-blue-700 focus:text-white focus:ring-2 focus:border-blue-700",
		navigation: "hover:bg-blue-100",
		neutral:    "hover:bg-gray-200 text-gray-700",
		success:    "hover:bg-green-200 text-green-700",
		warning:    "hover:bg-yellow-200 text-yellow-700"
	}.freeze

	def initialize(definition)
		@definition = definition
	end

	def prepare!
		set_bclass
		set_dclass
		set_iclass
	end

	private
		def button = @definition.button
		def kind   = @definition.kind

		def calendar_style
			styles = STYLES[:calendar].fetch(button[:color].to_sym)

			button[:t_class] = [
				styles[:tooltip],
				"absolute left-1/2 top-full", "-translate-x-1/2 mt-1", "z-40",
				"min-w-max", "rounded-lg border border-gray-200 shadow-md",
				"px-2 py-1 text-sm text-white", "opacity-0 pointer-events-none",
				"group-hover:opacity-100", "group-hover:pointer-events-auto",
				"transition-opacity"
			].join(" ")

			button[:b_class] = [
				button[:b_class], styles[:bg], styles[:hover_bg],
				"hover:text-white", "text-sm rounded-lg border", "relative group"
			].compact.join(" ")

			""
		end

		# set the button class depending on button type
		def set_bclass
			b_start  = "#{@definition.kind}-btn hover-z-30 pointer-events-auto"
			b_start += " #{button[:b_class]}" if button[:b_class]
			b_start += " font-bold" if @definition.bold?
			button[:b_class] = b_start + (@definition.kind!= :jump ? " m-1 inline-flex align-middle" : "")
		end

		# set the buttonn d_class depending on button type
		def set_dclass
			unless button[:d_class]
				b_colour  = " #{set_style}"
				b_colour += " font-bold" if @definition.bold?
				button[:d_class] = "inline-flex align-middle"
				case @definition.kind
				when :jump
					button[:d_class] = button[:d_class] + " m-1 text-sm"
					button[:label]   = "<br>#{button[:label]}".html_safe if button[:label]
				when :location, :whatsapp
					button[:tab]     = true
					button[:d_class] = button[:d_class] + " text-sm" if @definition.has_icon?
				else
					button[:d_class] += " font-semibold"
				end
				button[:d_class] += b_colour if b_colour
			end
			button[:d_class] += " hover-div" if button[:type] == :submit
		end

		# set the inner css for the button div
		def set_iclass
			case @definition.kind
			when :add, :delete, :link, :location, :stimulus
				button[:i_class] ||= "max-h-6 min-h-4 align-middle"
			when :add_nested, :remove
				button[:i_class] ||= "max-h-5 min-h-4 align-middle"
			when :jump
			else
				button[:i_class] ||= "max-h-7 min-h-5 align-middle"
			end
		end

		# set button higlight (if needed)
		def set_style
			case @definition.style
			when :calendar
				calendar_style
			else
				"rounded-md #{STYLES[@definition.style]}"
			end
		end
end
