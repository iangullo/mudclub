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

# app/models/calendar/event/presenter.rb
# ================================================
# Base Event presenter hooks - unspecialised
# ================================================
class Calendar::Event::Presenter
	attr_reader :event
	def initialize(event) = @event = event

	# No-op defaults — subclasses override only what they need.
	def form_fields(_view, policy: nil, team: nil, new: false, **) = []
	def form_table(_view, policy: nil, team: nil, new: false, **)  = nil
	def header_fragments(_view, res:, policy: nil, user: nil, **)  = res
	def pdf(_view, _pdf_context)                                   = nil
	def show_fields(_view, policy: nil, team: nil, **)             = []
	def show_targets(_view, policy: nil, team: nil, **)            = nil
	def show_table(_view, policy: nil, team: nil, **)              = nil

	# Layout hints
	def has_time?  = true
	def form_cols  = nil
	def show_cols  = nil
	def title_rows = nil

	# Flash helpers
	def created_notice = notice(:created) + notice_suffix
	def deleted_notice = notice(:deleted) + notice_suffix
	def updated_notice(initial, changed:)
		return UI::Status.msg(:no_data) unless changed
		return initial if initial == notice(:updated)
		initial + notice_suffix
	end

	private
		def notice(verb) = Calendar::Event.msg(verb, kind: event.kind_label)
		def notice_suffix = ": #{event.to_s(style: "notice")}"
		def location = @location ||= @event.location
		def team     = @team     ||= @event.team
		def club     = @club     ||= team&.club || @event.club
		def sport    = @sport    ||= team&.sport&.specific
		def category = @category ||= team&.category
		def division = @division ||= team&.division
		def season   = @season   ||= team&.season
end
