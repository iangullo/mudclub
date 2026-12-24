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

# app/components/button_component/behaviour.rb
# ================================================
# ButtonComponent::Behaviour for buttons
# ================================================
class ButtonComponent::Behaviour
	def initialize(definition)
		@definition = definition
	end

	def prepare!
		set_transport
		set_confirm
		set_data
	end

	private
		def button = @definition.button
		def kind   = @definition.kind

		# define confirmation dialog if needed
		def set_confirm
			question = @definition.confirm
			return button[:confirm] if button.key?(:confirm) && button[:confirm] != question
			return unless question

			button[:confirm] =
				case question
				when :anonymize, :clear, :delete
					"#{UI::Question.que(question).chop} '#{@definition.name}'?"

				when :save_changes
					if @definition.name == :continue_to && @definition.value != :publish_draft
						nil
					else
						UI::Question.que(question)
					end
				else
					UI::Question.que(question)
				end
		end

		# set the turbo data frame if required
		def set_data
			res = @definition.data&.dup || {}
			res[:action]        = button[:action]  if button.key?(:action)
			res[:turbo_action]  = "replace"        if button.key?(:replace)
			if button[:confirm].present?
				res[:turbo_confirm] = button[:confirm]
			else
				res.delete(:turbo_confirm)
			end

			if (method = set_method)
				res[:turbo_method]  = method
			end

			if kind == :stimulus
				res[:active_class] = "bg-blue-600 text-white ring ring-blue-300"
			else
				res[:turbo_frame] ||= button[:frame] || "_top"
			end

			if button[:working] || button[:type] == :submit
				unless button[:working] == false
					button[:controller] = "processing"
					button[:working]  ||= true
					res[:action]         = "processing#submit" unless button[:type] == :submit
				end
			else
				res[:controller]  = button[:controller] if button[:controller]
			end

			button[:data] = res unless res.empty?
		end

		# prepare method to be used on button click, if needed
		def set_method
			button.key?(:method) ? button[:method] : @definition.method
		end

		# handle outgoing messaging
		def set_transport
			case kind
			when :call
					button[:url] = "tel:#{button[:value]}"

			when :email
					button[:url] = "mailto:#{button[:value]}"

			when :whatsapp
					prefix = button[:web] ? "https://web.whatsapp.com/" : "whatsapp://"

					button[:url] =
							"#{prefix}send?phone=#{button[:value].delete(' ')}"

					button[:tab] = true
			end
		end
end
