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

# app/components/button_component.rb
# ================================================
# ButtonComponent - ViewComponent to manage regular buttons used in views
# ================================================
# button is a mudsplat with following fields:
# kind:, max_h: 6, icon: nil, label: nil, url: nil, turbo: nil, title: nil (provides tooltips)
# kinds of button:
# => :action: perform a specific controller action
# => :add: new item button
# => :add_nested: new nested-item
# => :back: go back to previous view
# => :call: make a phone call - if supported by device
# => :calendar_event: event link button in Calendar views
# => :cancel: non-modal form cancel
# => :clear: delete a set of data
# => :close: modal close
# => :delete: delete item
# => :edit: edit link_to
# => :email: prepare  an email to somebody
# => :export: export data to excel
# => :forward: switch to next view
# => :import: import data from excel
# => :jump: jump to another view
# => :link: link to open a url in this browser window
# => :location: link to open a maps location in another browser window
# => :login: login button
# => :menu: menu button
# => :remove: remove item from nested form or sortable list
# => :save: save form
# => :stimulus: trigger for stimulus action
# => :whatsapp: open whatsapp chat
# ================================================
class ButtonComponent < ApplicationComponent
	def initialize(**attrs)
		@button     = attrs.deep_dup

		@definition = ButtonComponent::Definition.new(@button)
		@definition.prepare!

		@behaviour = ButtonComponent::Behaviour.new(@definition)
		@behaviour.prepare!

		@appearance = ButtonComponent::Appearance.new(@definition)
		@appearance.prepare!

		set_icon
	end

	# generate html content
	def call
		d_data = { controller: @definition.controller.presence }
		d_data[:processing_working] = @definition.working if @definition.working
		content_tag(:div, class: @definition.d_class, align: @definition.align, data: d_data, title: @definition.title) do
			content_tag(:div, class: "relative") do
				if @definition.url
					target = "_blank" if @button[:tab]
					link_to(@definition.url, target:, class: @definition.b_class, data: @definition.data) do
					  concat(button_content)
						concat(render_tooltip) if @button[:tooltip]
					end
				else
					button_tag(class: @definition.b_class, type: @definition.type, data: @definition.data, name: @definition.name, value: @definition.value) do
						button_content
					end
				end
			end
		end
	end

	def render?
		@button.present?
	end

	private
		attr_reader :definition

		# label-icon content for the button
		def button_content
			c_class = "#{(@definition.kind == :jump) ? '' : 'inline-flex '}items-center "
			l_class = [ :jump, :link ].include?(@definition.kind) ? "" : "hidden sm:inline "
			content_tag(:div, class: c_class) do
				if @definition.flip?	# flip order - label first
					concat(content_tag(:span, @definition.label.presence, class: "#{l_class}mr-1")) if @definition.label.present?
					concat(render_image(@button)) if @definition.has_icon?
				else
					concat(render_image(@button)) if @definition.has_icon?
					concat(content_tag(:span, @definition.label.presence, class: "#{l_class}ml-1")) if @definition.label.present?
				end
				concat(button_cue) if @definition.working	# Processing visual cue element
			end
		rescue => e
			handle_error(e)
		end

		# define the processing cue contetn to be pushed
		def button_cue
			content_tag(:div, class: "flex rounded-md overflow-hidden w-full h-full bg-gray-300 opacity-75 absolute top-0 left-0 hidden", data: { processing_target: "processingCue" }) do
				image_tag("5-dots-fade.svg", class: "items-center align-center ml-3", title: UI::Status.val(:processing))
			end
		end

		# return button kind
		def kind = definition.kind

		def render_tooltip
		  tooltip = @button[:tooltip]
			case tooltip
			when nil
				nil
			when String
				render_tooltip_text(tooltip)
			else
				render_tooltip_hash(tooltip)
			end
		end

		def render_tooltip_text(text)
			content_tag(:div, text, class: @button[:t_class])
		end

		def render_tooltip_hash(tooltip)
			content_tag(:div, class: @button[:t_class]) do
				safe_join([
					tooltip[:text].present? ? content_tag(:p, tooltip[:text]) : nil,
					tooltip[:rows].present? ? render_tooltip_table(tooltip[:rows]) : nil
				].compact)
			end
		end

		def render_tooltip_table(rows)
			content_tag(:table, class: "table-auto text-left") do
				safe_join(
					rows.map do |row|
						content_tag(:tr) do
							safe_join(
								row.map { |cell| content_tag(:td, cell, class: "px-2 text-left") }
							)
						end
					end
				)
			end
		end

		# determine button icon depending on kind
		def set_icon
			@button[:size] ||= "25x25"

			# Only fill in the default symbol from the kind configuration.
			unless @button[:icon] || @definition.kind == :link
				@button[:symbol] ||= @definition.symbol
			end
			hashify_symbol(@button)
		end
end
