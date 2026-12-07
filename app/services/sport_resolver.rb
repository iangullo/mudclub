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

# app/models/sport_resolver.rb
#
# Determines the most likely Sport (as a specific instance) for a user action
# that needs one but didn't specify it — e.g. "new drill".
#
# Priority ladder (highest first):
#   1. explicit param          (params[:sport] / params[:sport_id])
#   2. session memory          (session[:drill_sport_id])
#   3. origin hint             (params[:from_sport_id])
#   4. user's active assignments (current teams → sport)
#   5. single club sport       (unambiguous)
#   6. server default          (Server.default_sport, if present)
#
# Returns a specific Sport instance (Basketball, …) or the generic Sport
# when the name has no registered subclass. Returns nil when nothing resolves.
class SportResolver
	def initialize(user:, params: {}, session: {}, club: nil)
		@user    = user
		@params  = params
		@session = session
		@club    = club || user&.club
	end

	def resolve
		candidates.each do |strategy|
			sport = strategy.call
			return sport.specific_or_self if sport
		end
		nil
	end

	# Exposed for callers that want the whole ordered list (e.g. selectors
	# that want to pre-highlight a sensible default but still show options).
	def candidates_for_ui
		candidates.lazy.map { |s| s.call&.specific_or_self }.reject(&:nil?).to_a
	end

	private
		def candidates
			[
				method(:from_param),
				method(:from_session),
				method(:from_origin),
				method(:from_assignments),
				method(:from_single_club_sport),
				method(:from_server_default)
			]
		end

		# ── 1 & 2 ── explicit signals ──────────────────────────────
		def from_param
			id = @params[:sport_id] || @params[:sport]
			lookup(id)
		end

		def from_session
			lookup(@session[:drill_sport_id])
		end

		def from_origin
			lookup(@params[:from_sport_id])
		end

		def lookup(value)
			return nil if value.blank?
			Sport.fetch(value)          # already returns specific
		rescue ArgumentError
			nil
		end

		# ── 3 ── user's active assignments ─────────────────────────
		# Adjust the joins to your actual Team→Sport chain (division/category).
		def from_assignments
			return nil unless @user

			sport_ids = @user.assignments.current
				.joins(team: { division: :sport })   # ← adapt to real schema
				.distinct
				.pluck("sports.id")

			return nil unless sport_ids.one?
			Sport.find_by(id: sport_ids.first)
		rescue ActiveRecord::StatementInvalid
			nil   # defensive: schema drift shouldn't break drill creation
		end

		# ── 4 ── unambiguous club sport ────────────────────────────
		def from_single_club_sport
			return nil unless @club

			sports = @club.sports
			return nil unless sports.one?
			sports.first
		end

		# ── 5 ── server default ────────────────────────────────────
		def from_server_default
			return nil unless Server.respond_to?(:default_sport)
			Sport.fetch(Server.default_sport)
		rescue ArgumentError, NameError
			nil
		end
end
