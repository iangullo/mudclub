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
# ButtonComponent - ViewComponent to manage regular buttons used in views
class ButtonComponent < ApplicationComponent
	KIND_STYLES = {
		anonymize:  "hover:bg-red-200 text-red-700",
		delete:     "hover:bg-red-200 text-red-700",
		remove:     "hover:bg-red-200 text-red-700",
		clear:      "hover:bg-red-200 text-red-700",
		close:      "hover:bg-red-200 text-red-700",
		cancel:     "hover:bg-red-200 text-red-700",
		discard:    "hover:bg-red-200 text-red-700",

		edit:       "hover:bg-yellow-200 text-yellow-700",
		attach:     "hover:bg-yellow-200 text-yellow-700",

		save:       "hover:bg-green-200 text-green-700",
		import:     "hover:bg-green-200 text-green-700",
		export:     "hover:bg-green-200 text-green-700",
		add:        "hover:bg-green-200 text-green-700",
		add_nested: "hover:bg-green-200 text-green-700",
		publish:    "hover:bg-green-200 text-green-700",

		jump:       "hover:bg-blue-100",
		link:       "hover:bg-blue-100",
		location:   "hover:bg-blue-100",

		back:       "hover:bg-gray-200 text-gray-700",
		forward:    "hover:bg-gray-200 text-gray-700",

		menu:       "bg-blue-900 text-gray-200 hover:bg-blue-700 hover:text-white focus:bg-blue-700 focus:text-white focus:ring-2 focus:border-blue-700",
		login:      "bg-blue-900 text-gray-200 hover:bg-blue-700 hover:text-white focus:bg-blue-700 focus:text-white focus:ring-2 focus:border-blue-700",

		action:     "bg-gray-100 text-gray-700 hover:bg-gray-300 hover:text-gray-700 focus:bg-gray-300 focus:text-gray-700 focus:ring-2 focus:border-gray-300",
		call:       "bg-gray-100 text-gray-700 hover:bg-gray-300 hover:text-gray-700 focus:bg-gray-300 focus:text-gray-700 focus:ring-2 focus:border-gray-300",
		email:      "bg-gray-100 text-gray-700 hover:bg-gray-300 hover:text-gray-700 focus:bg-gray-300 focus:text-gray-700 focus:ring-2 focus:border-gray-300",
		whatsapp:   "bg-gray-100 text-gray-700 hover:bg-gray-300 hover:text-gray-700 focus:bg-gray-300 focus:text-gray-700 focus:ring-2 focus:border-gray-300",
		stimulus:   "bg-gray-100 text-gray-700 hover:bg-gray-300 hover:text-gray-700 focus:bg-gray-300 focus:text-gray-700 focus:ring-2 focus:border-gray-300"
	}.freeze

	def initialize(**attrs)
		validate(attrs)
		@input  = attrs
		@button = attrs.deep_dup
		parse_button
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

	# determine class of item depending on kind
	def parse_button
		hashify_symbol(@button)
		set_bclass
		set_dclass
		set_iclass
		set_icon
		set_data
		@button[:align] ||= "center"
	end

	# determine button icon depending on kind
	def set_icon
		case @button[:kind]
		when :back, :forward, :cancel
			@button[:turbo]   = "_top"
		when :call
			@button[:url]     = "tel:#{@button[:value]}"
		when :anonymize, :clear, :delete
			@button[:turbo]   = "_top"
			@button[:confirm] = UI::Question.que(@button[:kind]).chop + " \'#{@button[:name]}\'?"
		when :discard
			@button[:confirm] = UI::Question.que(:discard_changes)
		when :email
			@button[:url]     = "mailto:#{@button[:value]}"
		when :import
			@button[:confirm] = UI::Question.que(:import)
		when :jump
			@button[:size]  ||= "50x50"
			@button[:turbo] ||= "_top"
		when :publish, :save
			@button[:confirm] = UI::Question.que(:save_changes)
		when :whatsapp
			@button[:url]  = @button[:web] ? "https://web.whatsapp.com/" : "whatsapp://"
			@button[:url] += "send?phone=#{@button[:value].delete(' ')}"
		end
		@button[:label]  ||= UI::Action.act(@button[:kind]) if [ :anonymize, :back, :cancel, :clear, :edit, :export, :import, :save, :discard, :publish ].include?(@button[:kind])
		@button[:size]   ||= "25x25"
		@button[:symbol] ||= { concept: @button[:kind].to_s, options: { type: :button } } unless @button[:icon] || @button[:kind] == :link
		if @button[:symbol]
			@button[:symbol][:options][:size] ||= @button[:size]
			@button[:symbol][:options][:css]  ||= @button[:i_class]
		end
	end

	# set the @button class depending on button type
	def set_bclass
		b_start  = "#{@button[:kind]}-btn z-40 pointer-events-auto"
		b_start += " #{@button[:b_class]}" if @button[:b_class]
		@button[:name] ||= @button[:kind].to_s
		case @button[:kind]
		when :add_nested
			@button[:action] ||= "nested-form#add"
		when :anonymize, :cancel, :clear, :save, :import, :export, :login, :back, :forward, :publish, :discard
			b_start += " font-bold"
		when :close
			@button[:action] ||= "turbo-modal#hideModal"
			b_start += " font-bold"
		when :remove
			@button[:action] ||= "nested-form#remove"
		when :stimulus
			@button[:type] = "button"
		end
		@button[:flip] ||= true if [ :edit, :export, :import, :publish, :save ].include? @button[:kind]
		unless @button[:title]
			case @button[:kind]
			when :add, :add_nested, :back, :cancel, :clear, :close, :delete, :edit, :email, :export, :forward, :import, :login, :logout, :remove, :save
				@button[:title] = UI::Action.act(@button[:kind])
			else
				@button[:title] = @button[:label]
			end
		end
		@button[:type]  ||= :submit if @button[:kind].to_s =~ /^(save|import|login)$/
		@button[:replace] = true if @button[:kind].to_s =~ /^(cancel|close|save|back|publish|discard)$/
		@button[:b_class] = b_start + (@button[:kind]!= :jump ? " m-1 inline-flex align-middle" : "")
	end

	# set the buttonn d_class depending on button type
	def set_dclass
		unless @button[:d_class]
			b_colour = set_colour
			@button[:d_class] = "inline-flex align-middle"
			case @button[:kind]
			when :jump
				@button[:d_class] = @button[:d_class] + " m-1 text-sm"
				@button[:label]   = safe_join([ "<br>".html_safe, @button[:label] ]) if @button[:label]
			when :location, :whatsapp
				@button[:tab]     = true
				@button[:d_class] = @button[:d_class] + " text-sm" if has_icon?
			when :action, :back, :call, :cancel, :clear, :close, :discard, :edit, :email, :export, :forward, :import, :login, :publish, :save, :stimulus
				b_colour += " font-bold"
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

	# set button higlight (if needed)
	def set_colour
		" rounded-md " + (KIND_STYLES[@button[:kind]] || "")
	end

	# set the turbo data frame if required
	def set_data
		res = @button[:data] ? @button[:data] : {}
		res[:action]        = @button[:action]  if @button.key?(:action)
		res[:turbo_action]  = "replace"         if @button.key?(:replace)
		res[:turbo_confirm] = @button[:confirm] if @button.key?(:confirm)
		if (method = set_method)
			res[:turbo_method] = method
		end

		if @button[:kind] == :stimulus
			res[:active_class] = "bg-blue-600 text-white ring ring-blue-300"
		else
			res[:turbo_frame] = (@button[:frame] ? @button[:frame] : "_top")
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

	def set_method
		return @button[:method] if @button.key?(:method)

		case @button[:kind]
		when :anonymize         then :patch
		when :clear, :delete    then :delete
		when :discard, :publish then :post
		end
	end

	# validate the button attributes received are well defined
	def validate(attrs)
		required_keys = [ :kind ] # Add other keys that are required
		required_keys << :url if [
			:add, :anonymize, :back, :clear, :delete, :discard, :edit,
			:export, :forward, :jump, :link, :menu, :publish
		].include?(attrs[:kind])
		required_keys.each do |key|
			unless attrs.key?(key)
				raise ArgumentError, "Button attributes are missing the required key: #{key}"
			end
		end
	end
end
