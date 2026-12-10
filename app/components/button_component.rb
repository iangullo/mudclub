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

# ButtonComponent - ViewComponent to manage regular buttons used in views
# button is a mudsplat with following fields:
# kind:, max_h: 6, icon: nil, label: nil, url: nil, turbo: nil, title: nil (provides tooltips)
# kinds of button:
# => :action: perform a specific controller action
# => :add: new item button
# => :add_nested: new nested-item
# => :back: go back to previous view
# => :call: make a phone call - if supported by device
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
#
class ButtonComponent < ApplicationComponent
	STYLES = {
		action:    "bg-gray-100 text-gray-700 hover:bg-gray-300 hover:text-gray-700 focus:bg-gray-300 focus:text-gray-700 focus:ring-2 focus:border-gray-300",
		danger:    "hover:bg-red-200 text-red-700",
		menu:      "bg-blue-900 text-gray-200 hover:bg-blue-700 hover:text-white focus:bg-blue-700 focus:text-white focus:ring-2 focus:border-blue-700",
		navigation: "hover:bg-blue-100",
		neutral:   "hover:bg-gray-200 text-gray-700",
		success:   "hover:bg-green-200 text-green-700",
		warning:   "hover:bg-yellow-200 text-yellow-700"
	}.freeze

	KINDS = {

		# Generic action button
		action: { style: :action, bold: true },

		# CRUD

		add: { style: :success, symbol: :add },

		add_nested: {
			style: :success, action: "nested-form#add",
			symbol: :add
		},

		anonymize: {
			style: :danger, frame: "_top", method: :patch, confirm: :anonymize,
			auto_label: true, bold: true, symbol: :anonymize
		},

		clear: {
			style: :danger, frame: "_top", method: :delete, confirm: :clear,
			auto_label: true, bold: true, symbol: :clear
		},

		delete: {
			style: :danger, frame: "_top", method: :delete, confirm: :delete,
			symbol: :delete
		},

		edit: {
			style: :warning, auto_label: true, flip: true, bold: true,
			symbol: :edit
		},

		remove: {
			style: :danger, action: "nested-form#remove",
			symbol: :remove
		},

		# Navigation

		back: {
			style: :neutral, frame: "_top",
			auto_label: true, bold: true, replace: true, symbol: :back
		},

		forward: {
			style: :neutral, frame: "_top",
			auto_label: true, bold: true, symbol: :forward
		},

		jump: { style: :navigation, frame: "_top", size: "50x50" },

		link: { style: :navigation },

		location: { style: :navigation, tab: true, symbol: :location },

		# Forms

		cancel: {
			style: :danger, frame: "_top",
			auto_label: true, bold: true, replace: true,
			symbol: :cancel
		},

		close: {
			style: :danger, action: "turbo-modal#hideModal",
			auto_label: true, bold: true, replace: true,
			symbol: :close
		},

		discard: {
			style: :danger, method: :post, confirm: :discard_changes,
			auto_label: true, bold: true, replace: true,
			symbol: :cancel
		},

		save: {
			style: :success, type: :submit, confirm: :save_changes,
			auto_label: true, flip: true, bold: true, replace: true,
			symbol: :save
		},

		login: {
			style: :menu, type: :submit, bold: true,
			symbol: :login
		},

		# Import / Export

		import: {
			style: :success, type: :submit, confirm: :import,
			auto_label: true, flip: true, bold: true, symbol: :import
		},

		export: {
			style: :success,
			auto_label: true, flip: true, bold: true, symbol: :export
		},

		# External communication

		call: { style: :action, symbol: :call },
		email: { style: :action, symbol: :email },
		whatsapp: { style: :action, tab: true, symbol: :whatsapp },

		# Menus

		menu: { style: :menu },
		stimulus: { style: :action, type: :button, bold: true }

	}.freeze

	EMPTY_KIND = {}.freeze

	def initialize(**attrs)
		validate(attrs)

		@button = attrs.deep_dup
		prepare_button
	end

	# generate html content
	def call
		d_data = { controller: @button[:controller].presence }
		d_data[:processing_working] = @button[:working] if @button[:working]
		content_tag(:div, class: @button[:d_class], align: @button[:align], data: d_data, title: @button[:title]) do
			content_tag(:div, class: "relative") do
				if @button[:url]
					target = "_blank" if @button[:tab]
					link_to(@button[:url], target:, class: @button[:b_class], data: @button[:data]) do
						button_content
					end
				else
					button_tag(class: @button[:b_class], type: @button[:type], data: @button[:data], name: @button[:name], value: @button[:value]) do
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

	# use the configuration to determine default attributes
	def apply_kind_defaults
		kind.each do |key, value|
			@button[key] = value unless @button.key?(key)
		end
		@button[:label] ||= UI::Action.act(@button[:kind]) if kind[:auto_label]
		@button[:name]  ||= @button[:kind].to_s
	end

	# label-icon content for the button
	def button_content
		c_class = "#{(@button[:kind] == :jump) ? '' : 'inline-flex '}items-center "
		l_class = [ :jump, :link ].include?(@button[:kind]) ? "" : "hidden sm:inline "
		content_tag(:div, class: c_class) do
			if @button[:flip]	# flip order - label first
				concat(content_tag(:span, @button[:label].presence, class: "#{l_class}mr-1")) if @button[:label].present?
				concat(render_image(@button)) if has_icon?
			else
				concat(render_image(@button)) if has_icon?
				concat(content_tag(:span, @button[:label].presence, class: "#{l_class}ml-1")) if @button[:label].present?
			end
			concat(button_cue) if @button[:working]	# Processing visual cue element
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

	# returns true if we ahve an icon or a symbol defined
	def has_icon?
		@button[:icon].present? || @button[:symbol].present?
	end

	# return button kind attributes
	def kind
		@kind ||= KINDS.fetch(@button[:kind], EMPTY_KIND)
	end

	# determine class of item depending on kind
	def prepare_button
		apply_kind_defaults
		set_transport
		set_confirm
		set_bclass
		set_dclass
		set_iclass
		set_icon
		set_data
	end

	# define confirmation dialog if needed
	def set_confirm
		question = kind[:confirm]
		return @button[:confirm] if @button.key?(:confirm) && @button[:confirm] != question
		return unless question

		@button[:confirm] =
			case question
			when :anonymize, :clear, :delete
				"#{UI::Question.que(question).chop} '#{@button[:name]}'?"

			when :save_changes
				if @button[:name] == :continue_to && @button[:value] != :publish_draft
					nil
				else
					UI::Question.que(question)
				end
			else
				UI::Question.que(question)
			end
	end

	# set button higlight (if needed)
	def set_colour
		" rounded-md #{STYLES[kind[:style]]}"
	end

	# set the turbo data frame if required
	def set_data
		res = @button[:data]&.dup || {}
		res[:action]        = @button[:action]  if @button.key?(:action)
		res[:turbo_action]  = "replace"         if @button.key?(:replace)
		if @button[:confirm].present?
			res[:turbo_confirm] = @button[:confirm]
		else
			res.delete(:turbo_confirm)
		end

		if (method = set_method)
			res[:turbo_method]  = method
		end

		if @button[:kind] == :stimulus
			res[:active_class] = "bg-blue-600 text-white ring ring-blue-300"
		else
			res[:turbo_frame] ||= @button[:frame] || "_top"
		end

		if @button[:working] || @button[:type] == :submit
			unless @button[:working] == false
				@button[:controller] = "processing"
				@button[:working]  ||= true
				res[:action]         = "processing#submit" unless @button[:type] == :submit
			end
		else
			res[:controller]  = @button[:controller] if @button[:controller]
		end

		@button[:data] = res unless res.empty?
	end

	# determine button icon depending on kind
	def set_icon
		@button[:size] ||= "25x25"

		# Only fill in the default symbol from the kind configuration.
		unless @button[:icon] || @button[:kind] == :link
			@button[:symbol] ||= kind[:symbol]
		end
		hashify_symbol(@button)
	end

	def set_method
		if @button.key?(:method)
			@button[:method]
		else
			kind[:method]
		end
	end

	# handle outgoing messaging
	def set_transport
		case @button[:kind]
		when :call
				@button[:url] = "tel:#{@button[:value]}"

		when :email
				@button[:url] = "mailto:#{@button[:value]}"

		when :whatsapp
				prefix = @button[:web] ? "https://web.whatsapp.com/" : "whatsapp://"

				@button[:url] =
						"#{prefix}send?phone=#{@button[:value].delete(' ')}"

				@button[:tab] = true
		end
	end

	# set the @button class depending on button type
	def set_bclass
		b_start  = "#{@button[:kind]}-btn z-40 pointer-events-auto"
		b_start += " #{@button[:b_class]}" if @button[:b_class]
		b_start += " font-bold" if kind[:bold]
		@button[:b_class] = b_start + (@button[:kind]!= :jump ? " m-1 inline-flex align-middle" : "")
	end

	# set the buttonn d_class depending on button type
	def set_dclass
		unless @button[:d_class]
			b_colour  = set_colour
			b_colour += " font-bold" if kind[:bold]
			@button[:d_class] = "inline-flex align-middle"
			case @button[:kind]
			when :jump
				@button[:d_class] = @button[:d_class] + " m-1 text-sm"
				@button[:label]   = safe_join([ "<br>".html_safe, @button[:label] ]) if @button[:label]
			when :location, :whatsapp
				@button[:tab]     = true
				@button[:d_class] = @button[:d_class] + " text-sm" if has_icon?
			else
				@button[:d_class] += " font-semibold"
			end
			@button[:d_class] += b_colour if b_colour
		end
		@button[:d_class] += " hover-div" if @button[:type] == :submit
	end

	# set the inner css for the button div
	def set_iclass
		case @button[:kind]
		when :add, :delete, :link, :location, :stimulus
			@button[:i_class] ||= "max-h-6 min-h-4 align-middle"
		when :add_nested, :remove
			@button[:i_class] ||= "max-h-5 min-h-4 align-middle"
		when :jump
		else
			@button[:i_class] ||= "max-h-7 min-h-5 align-middle"
		end
	end

	# validate the button attributes received are well defined
	def validate(attrs)
		required_keys = [ :kind ] # Add other keys that are required
		required_keys << :url if [
			:add, :anonymize, :back, :clear, :delete, :discard,
			:edit, :export, :forward, :jump, :link, :menu
		].include?(attrs[:kind])
		required_keys.each do |key|
			unless attrs.key?(key)
				raise ArgumentError, "Button attributes are missing the required key: #{key}"
			end
		end
	end
end
