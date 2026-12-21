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

# app/models/competition/match/presenter.rb
# ================================================
# helpers to handle presentation of Compettion::Match objects
# ================================================
class Competition::Match::Presenter < ::Calendar::Event::Presenter
	def form_cols  = 2

	def show_fields(policy: nil, team: nil, cal: nil, **)
	  layout_fields(edit: false, new: false)
	end

	def show_table(policy: nil, team: nil, cal: nil, rdx: nil)
		roster_table(edit: false, cal:, rdx:)
	end

	def form_fields(policy: nil, team: nil, cal: nil, new: false, **)
		layout_fields(edit: true, new:)
	end

	def form_table(policy: nil, team: nil, cal: nil, new: false)
		new ? nil : roster_table(edit: true, cal:)
	end

	def header_fragments(res:, policy: nil, form: nil, cols: nil, cal: nil, **)
		res << [ item.subtitle(category.name), item.gap ]
		res << [ item.gap(1), item.string("#{division.name} (#{season.name})"), item.gap ]

		if form
			res[0][1][:cols] = nil
			res << [
				item.gap(1),
				item.side_cell(sport.term(:match), align: :left, cols: 2)
			]
			res << [
				item.symbol(:location, { title: Location.label }, align: :right),
				item.field(
					kind: :select_collection,
					key: :location_id,
					options: Location.home,
					value: event.location_id,
					s_target: "data-match-location-target='locationId'",
					cols: 6
				),
				item.hidden_input(:homecourt_id, team.homecourt_id, i_data: { match_location_target: "homeCourtId" })
			]
		else
			if location.gmaps_url
				res.last << item.button(
					{ kind: :location, symbol: :gmaps, url: location.gmaps_url, label: location.name },
					cols: 2
				)
			end
			if policy&.attendance?
				res << [
					item.gap(1),
					item.side_cell(team.term(:match), align: :left, cols: 2),
					item.button(
						{
							kind: :link,
							symbol: :attendance,
							label: team.term(:match, :roster),
							url: event_action_path(:attendance, cal:),
							frame: :modal
						},
						align: :left,
						cols: 2
					)
				]
				res << item.gap_row
			end
		end
		res
	end

	# PDF rendering not quite implemented for Match — returns bare.
	# When completed, should dump stats as well
	def pdf(pdf_context)
		pdf_context.pdf_subtitle(team.term(:match, :roster))
		team.athletes.by_number.each do |athlete|
			pdf_context.pdf_label_text(label: athlete.to_s(style: 3), text: "_")
		end
		pdf_context.pdf_separator_line(style: "empty")
		pdf_context.pdf_subtitle(::Training::Task.fld(:remarks))
	end

	# shows active roster for a match
	def roster_table(edit:, cal: nil, rdx: nil)
		rule  = sport.rules.key(team.category.rules)
		if (outings = sport.match_outings(rule))
			table = outings_table(outings, edit:, rdx:)
			return table if table
		end
		stats_table(edit:, cal:, rdx:)
	end

	private

		def column_visible?(col, edit:)
			return false if col[:only] == :show && edit
			return false if col[:only] == :edit && !edit
			true
		end

		def header_cell(col, edit:)
			case col[:kind]
			when :stat
				stat  = sport.statistics.fetch(col[:key])
				value = s_label(col[:key])
				value = "#{value} (#{stat[:units]})" if stat[:units]
				item.field(kind: :normal, value:, align: :center, hide_mobile: col[:hide_mobile])
			when :pair
				item.field(kind: :normal, value: s_label(col[:label]), cols: 3, align: :center, hide_mobile: col[:hide_mobile])
			end
		end

		def match_score_fields(home, score, periods, t_pers, head, t_home, t_away, edit: false)
			rsc = { ours: 0, opps: 0 }
			1.upto(t_pers) do |key|
				per = periods.key(key)
				val = score[per]
				if val
					rsc[:ours] += val[:ours]
					rsc[:opps] += val[:opps]
				end
				head << item.top_cell(sport.t_path(:periods, :values, "#{per}_short".to_sym))
				team_period_score(home, per, t_home, t_away, val, edit:)
			end
			if edit || (rsc[:ours] == rsc[:opps] && rsc[:ours] > 0)
				head << item.top_cell(sport.t_path(:periods, :values, :ot_short))
				team_period_score(home, :ot, t_home, t_away, score[:ot], edit:)
			end
		end

		def match_stats_header(edit: false)
			fields = [
				item.field(kind: :normal, value: Assignment.fld(:number, :short), align: :center),
				item.field(kind: :normal, value: Person.fld(:name))
			]
			sport.match_columns.each do |col|
				next unless column_visible?(col, edit:)
				fields << header_cell(col, edit:)
			end
			fields
		end

		def match_stats_row(athlete, stats, edit: false)
			prefix = "#{athlete.id}_0_"

			fields = [
				item.field(kind: :normal, value: athlete.number, align: :center),
				item.field(kind: :normal, value: athlete.s_name)
			]

			sport.match_columns.each do |col|
				next unless column_visible?(col, edit:)
				fields.concat(row_cells(col, prefix, stats, edit:))
			end
			fields
		end

		def normal_label(value, align: :right)
			item.normal_cell(value, align:, class: "text-center border p-1")
		end

		def layout_fields(edit: false, new: false)
			gender = team.category.female? ? :female : nil
			t_pers = sport.match_periods(team.category.rules)
			t_cols = t_pers + (edit ? 3 : 2)
			head   = edit ? [ item.side_cell(sport.term(:match, :home), cols: 2, align: :left) ] : [ item.gap(1) ]
			t_home = team_name(home: event.home?, edit:)
			t_away = team_name(home: !event.home?, edit:)

			if new
				fields = [ [] ]
				head   = [ item.gap(2) ] + head
				t_home = [ item.gap(2) ] + t_home
				t_away = [ item.gap(2) ] + t_away
			else
				fields  = [ item.gap_row(cols: t_cols) ]
				score   = sport.match_score(event.id)
				periods = sport.periods
				match_score_fields(event.home?, score, periods, t_pers, head, t_home, t_away, edit:)
				head << item.top_cell(Stat.fld(:total, :short))
				team_period_score(event.home?, :tot, t_home, t_away, score[:tot], edit:)
			end

			fields += [ head, t_home, t_away ]

			unless new
				fields << item.gap_row(cols: t_pers + 3)
				fields << [ item.side_cell(sport.term(:athlete, :plural, gender:), align: :left, cols: t_cols) ]
			end
			fields
		end

		def outings_cell(q_val, quarter, athlete, edit:)
			if edit
				item.field(
					kind: :checkbox_q, key: :outings, athlete_id: athlete.id,
					q: "q#{quarter}", value: q_val, align: :center,
					class: "", data: { columnId: "q#{quarter}" }
				)
			elsif q_val == 1
				item.symbol(:yes, {}, class: "border")
			else
				item.gap(1, class: "border p-1")
			end
		end

		# Limits-derived configuration: { tot:, act:, first:, min:, max: } or nil
		# when the ruleset has no :outings block (e.g. :fiba).
		def outings_data(rule)
			t_rules = rule.is_a?(Integer) ? sport.rules.key(rule) : rule&.to_sym
			config  = sport.limits[t_rules] || {}
			data    = (config[:outings] || {}).dup
			data[:tot] = config.dig(:periods, :regular)
			data[:act] = config.dig(:playing, :max)
			data[:tot].nil? ? nil : data
		end

		# Header row (number, name, one cell per quarter).
		# Returns [title_cells, quarter_count].
		def outings_header(outings)
			title = [
				item.normal_cell(Assignment.fld(:number, :short)),
				item.normal_cell(Person.fld(:name))
			]
			q_count = outings[:total]
			1.upto(q_count) do |i|
				title << item.normal_cell(sport.t_path(:periods, :values, "q#{i}_short".to_sym))
			end
			[ title, q_count ]
		end

		# Red-highlight any quarter column whose count ≠ expected active count.
		def outings_highlight(rows, tallies, data, q_count)
			1.upto(q_count) do |q|
				next if tallies[q] == data[:act]
				rows.each do |row|
					cell = row[:items][1 + q]
					cell[:class] = "#{cell[:class]} bg-red-300".strip
				end
			end
		end

		# One athlete's outings row. Mutates `tallies` — { quarter => count }.
		def outings_row(athlete, data, tallies, edit:, rdx:, q_count:)
			stats  = Stat.fetch(kind: :athlete, athlete_id: athlete.id, stats: event.stats, create: false)
			kind   = edit ? :text : :normal
			row    = { items: [
				item.field(kind:, value: athlete.number.to_s, align: :center),
				item.field(kind:, value: athlete.s_name)
			] }
			unless edit
				row[:url]   = event.attendee_url(athlete, rdx:)
				row[:frame] = :modal
			end

			outings_count = 0
			1.upto(q_count) do |q|
				q_val = Stat.fetch(period: q, stats:, create: false).first&.value.to_i
				row[:items] << outings_cell(q_val, q, athlete, edit:)

				next unless q_val == 1
				outings_count += 1 if !edit && q <= data[:first]
				tallies[q]    += 1 unless edit
			end

			row[:classes] = outings_row_classes(outings_count, data)
			row
		end

		def outings_row_classes(outings_count, data)
			(outings_count < data[:min] || outings_count > data[:max]) ?
				[ "border", "px-1", "py-1", "bg-red-300" ] : []
		end

		def outings_table(outings, edit: false, rdx: nil)
			data = outings_data(team.category.rules)
			return nil unless data

			title, q_count = outings_header(outings)
			tallies        = Hash.new(0)
			rows           = event.athletes.map do |athlete|
				outings_row(athlete, data, tallies, edit:, rdx:, q_count:)
			end

			outings_highlight(rows, tallies, data, q_count) unless edit

			{ title:, rows:, data:, controller: "outings" }
		end

		def row_cells(col, prefix, stats, edit:)
			hide = col[:hide_mobile]
			case col[:kind]
			when :stat
				[ sport.stat_field(prefix, stats, sport.statistics.fetch(col[:key]), edit:, hide_mobile: hide) ]
			when :pair
				[
					sport.stat_field(prefix, stats, sport.statistics.fetch(col[:made]),    edit:, hide_mobile: hide),
					item.field(kind: :normal, value: "/", hide_mobile: hide),
					sport.stat_field(prefix, stats, sport.statistics.fetch(col[:attempt]), edit:, hide_mobile: hide)
				]
			end
		end

		def s_label(stat, short: true)
			sport.statistics.val(stat, short ? :short : :label)
		end

		def stats_table(edit: false, cal: nil, rdx: nil)
			title   = match_stats_header(edit:)
			rows    = []
			e_stats = event.stats
			event.athletes.each do |athlete|
				a_stats     = Stat.fetch(athlete_id: athlete.id, period: 0, stats: e_stats, create: false)
				row         = { items: [] }
				row[:url]   = event.attendee_url(athlete, cal:, rdx:) unless edit
				row[:frame] = :modal
				row[:items] = match_stats_row(athlete, a_stats, edit:)
				rows << row
			end
			{ title:, rows: }
		end

		def team_name(home:, edit: false)
			if edit
				action = "change->match-location#selectHomeCourt"
				rivals = team.rival_teams_info
				if home
					[
						item.radio_button(
							key: :home, value: true,
							checked: event.home, align: :right,
							data: { action:, match_location_target: "homeRadio" }
						),
						item.side_cell(team.to_s, align: :left)
					]
				else
					[
						item.radio_button(
							key: :home, value: false,
							checked: !event.home, align: :right,
							data: { action: }
						),
						item.text_box(
							key: :name, value: event.name,
							placeholder: sport.term(:rival, :default),
							options: rivals.keys, size: 12,
							data: {
								action:, homecourts: rivals.values,
								match_location_target: "rivalName"
							}
						)
					]
				end
			else
				[ item.side_cell(home ? team.to_s : event.name, align: :left) ]
			end
		end

		def team_period_score(home, period, t_home, t_away, val, edit: false)
			p_home = (val ? (home ? val[:ours] : val[:opps]) : 0)
			p_away = (val ? (home ? val[:opps] : val[:ours]) : 0)
			k_tail = "_#{period}_1"
			k_home = "#{(home ? 'ours' : 'opps')}#{k_tail}"
			k_away = "#{(home ? 'opps' : 'ours')}#{k_tail}"
			if edit
				t_home << item.number_box(key: k_home, value: p_home)
				t_away << item.number_box(key: k_away, value: p_away)
			else
				t_home << normal_label(p_home)
				t_away << normal_label(p_away)
			end
		end
end
