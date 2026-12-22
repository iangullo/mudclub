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

# app/models/competition/match.rb
# ================================================
# Event specialization for Training events
# ================================================
class Competition::Match < Calendar::Event
	localized_as "competition.match"
	def presenter = @presenter ||= Presenter.new(self)

	# return name of associated symbol
	def symbol
		concept   = "match"
		namespace = self&.team&.sport&.name || "sport"
		{ concept:, options: { namespace: } }
	end

	# return match title
	def title(show: nil, copy: nil, print: nil)
		return "#{to_hash[:home_t]} - #{to_hash[:away_t]}" if print
		team.to_s
	end

	# string view of object
	def to_s(style: nil)
		res = self.kind_label

		unless style != "short"
			m_row = self.to_hash
			home  = m_row[:home_t] + " [" + m_row[:home_p].to_s + "]"
			away  = "[" + m_row[:away_p].to_s + "] " + m_row[:away_t]
			res   = home + "-" + away
		end

		res += " (#{self.date_string})" if style == "notice"
		res
	end

	#-------------------------------------
	# Match-specific helpers
	#-------------------------------------

	def row_summary
		to_hash.values.map { |val| [ val.to_s, 1 ] }
	end

	# hash view of match score
	# {home_t:, home_p, away_t:, away_p}
	def to_hash(mode: 1)
		m_score = total_score
		ours = m_score[:ours]
		opps = m_score[:opps]
		if home?
			{ home_t: ours[:team], home_p: ours[:points], away_t: opps[:team], away_p: opps[:points] }
		else
			{ home_t: opps[:team], home_p: opps[:points], away_t: ours[:team], away_p: ours[:points] }
		end
	end

	# Scores accessor modes:
	# places  our team first
	def total_score
		score = team.sport.specific.match_score(self.id)
		our_s = { team: team.to_s, points: score[:tot][:ours] }
		opp_s = { team: self.name, points: score[:tot][:opps] }
		{ ours: our_s, opps: opp_s }
	end

	private
		# Match scheduling
		def apply_schedule(date)
			return unless team

			proposal = Calendar::Schedule.new(team:).propose(date, kind: :match)

			if proposal
				proposal.apply_to(self)
			else
				self.start_time  = (date + 16.hours).to_datetime
				self.duration    = 120
				self.location_id = team.homecourt_id
			end
		end
end
