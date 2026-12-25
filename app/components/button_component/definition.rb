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

# app/components/button_component/definition.rb
# ================================================
# ButtonComponent::Definition - setup for ButtonComponents
# ================================================
class ButtonComponent::Definition
	attr_reader :button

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

		calendar_event: {
			style: :calendar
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

	def initialize(button)
		@button = button
	end

	def kind = @button[:kind]

	# returns true if we ahve an icon or a symbol defined
	def has_icon?
		@button[:icon].present? || @button[:symbol].present?
	end

	# convenient wrappers for common kind-bounded attributes
	def bold?    = @bold    ||= kind_attrs[:bold]
	def confirm  = @confirm ||= kind_attrs[:confirm]
	def frame    = @frame   ||= kind_attrs[:frame]
	def method   = @symbol  ||= kind_attrs[:method]
	def replace? = @frame   ||= kind_attrs[:replace]
	def style    = @style   ||= kind_attrs[:style]
	def symbol   = @symbol  ||= kind_attrs[:symbol]

	# other wrappers for relevant @button attributes:
	def action     = button[:action]
	def align      = button[:align]
	def b_class    = button[:b_class]
	def controller = button[:controller]
	def data       = button[:data]
	def d_class    = button[:d_class]
	def flip?      = button[:flip]
	def i_class    = button[:i_class]
	def label      = button[:label]
	def name       = button[:name]
	def title      = button[:title]
	def type       = button[:type]
	def value      = button[:value]
	def working    = button[:working]
	def url        = button[:url]


	def prepare!
		validate
		apply_kind_defaults
	end

	private

		# use the configuration to determine default attributes
		def apply_kind_defaults
			kind_attrs.each do |key, value|
				@button[key] = value unless @button.key?(key)
			end
			@button[:label] ||= UI::Action.act(@button[:kind]) if kind_attrs[:auto_label]
			@button[:name]  ||= @button[:kind].to_s
		end

		# return button kind attributes
		def kind_attrs
			@kind_attrs ||= KINDS.fetch(@button[:kind], EMPTY_KIND)
		end

		# validate the button attributes received are well defined
		def validate
			required_keys = [ :kind ] # Add other keys that are required
			required_keys << :url if [
				:add, :anonymize, :back, :calendar_event, :clear, :delete, :discard,
				:edit, :export, :forward, :jump, :link, :menu
			].include?(@button[:kind])
			required_keys.each do |key|
				unless @button.key?(key)
					raise ArgumentError, "Button attributes are missing the required key: #{key}"
				end
			end
		end
end
