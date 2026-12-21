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
module TeamsHelper
	# A Field Component with table for team attendance. obj is the parent object (player/team)
	def team_attendance_table
		# Check that the offline job has produced attendance data
		if (t_att = @team&.attendance)
			title = [
				{ kind: :normal, value: Assignment.fld(:number), align: :center },
				{ kind: :normal, value: Person.fld(:name) },
				{ kind: :normal, value: Calendar::Attendance.fld(:weekly) },
				{ kind: :normal, value: Calendar::Attendance.fld(:monthly) },
				{ kind: :normal, value: Season.label(:short) },
				{ kind: :normal, value: @team.term(:match, :short) }
			]

			rows  = Array.new
			m_tot = []
			@team.athletes.by_number.each do |athlete|
				p_att = athlete.attendance
				row = { url: path_for(athlete), frame: :modal, items: [] }
				row[:items] << { kind: :normal, value: athlete.number, align: :center }
				row[:items] << { kind: :normal, value: athlete.s_name }
				row[:items] << { kind: :percentage, value: p_att[:last7], align: :right }
				row[:items] << { kind: :percentage, value: p_att[:last30], align: :right }
				row[:items] << { kind: :percentage, value: p_att[:avg], align: :right }
				row[:items] << { kind: :normal, value: p_att[:matches], align: :center }
				m_tot << p_att[:matches]
				rows << row
			end
			rows << {
				items: [
					{ kind: :bottom, value: nil },
					{ kind: :bottom, align: :right, value: Stat.fld(:avg, :short) },
					{ kind: :percentage, value: t_att[:sessions][:week], align: :right },
					{ kind: :percentage, value: t_att[:sessions][:month], align: :right },
					{ kind: :percentage, value: t_att[:sessions][:avg], align: :right },
					{ kind: :normal, value: m_tot.sum / m_tot.size, align: :center }
				]
			}
			return { title:, rows:, chart: t_att[:sessions] }
		end
		nil
	end

	# Fields showing team coaches
	def team_coaches
		g_row   = item.gap_row(cols: 2)
		coaches = [ g_row ]
		unless (c_count = @team.coaches.count) == 0 # only create if there are coaches
			c_icon = item.symbol(:coach, { namespace: "sport", size: "30x30", title: @team.term(:coach, :plural) }, align: :right, class: "align-top", rows: c_count)
			c_first = true
			@team.coaches.current.each do |coach|
				if @policy.show?
					c_start = item.button({ kind: :link, label: coach.s_name, url: path_for(coach), frame: :modal, b_class: "items-center", d_class: "text-left" })
				else
					c_start = { kind: :string, value: coach.s_name, class: "align-middle text-left" }
				end
				c_contact = { kind: :contact, phone: coach.phone }
				coaches << (c_first ? [ c_icon, c_start, c_contact ] : [ c_start, c_contact ])
				c_first = false if c_first
			end
		end
		coaches << g_row
		coaches
	end

	# return HeaderComponent @fields for forms
	def team_form(action = :edit, cols: nil)
		res  = team_header(title: Team.act(action), cols:, edit: true)
		res.last << item.hidden_input(:rdx, @rdx) if @rdx
		res << [
			item.symbol(:user, align: :right),
			{ kind: :text_box, key: :nick, value: @team.nick, placeholder: @team.label, mandatory: { length: 3 }, cols: },
			item.hidden_input(:club_id, @club.id),
			item.hidden_input(:sport_id, (@sport&.id || 1))	# will need to break this up for multi-sports in future
		]
		res << [
			item.symbol(:category, { namespace: "sport" }, align: :right),
			{ kind: :select_collection, key: :category_id, options: Category.real, value: @team.category_id, cols: }
		]
		res << [
			item.symbol(:division, { namespace: "sport" }, align: :right),
			{ kind: :select_collection, key: :division_id, options: Division.real, value: @team.division_id, cols: }
		]
		res << [
			item.symbol(:home, {}, align: :right),
			{ kind: :select_collection, key: :homecourt_id, options: Location.search(club_id: @club.id).home, value: @team.homecourt_id, cols: }
		]
		unless @eligible_coaches.empty?
			res << [
				item.symbol(:coach, { namespace: "sport" }, align: :right),
				item.label(@team.term(:coach, :plural), class: "align-center", cols:)
			]
			res << [ item.gap, { kind: :select_checkboxes, key: :coach_membership_ids, options: @eligible_coaches, cols: } ]
		end
		res
	end

	# roster table view
	def team_roster_table(athletes = @athletes)
		title = team_roster_header

		rows  = Array.new
		athletes.each do |athlete|
			rows << team_roster_row(athlete)
		end

		{ title:, rows: }
	end

	# return a TableComponent for the teams given
	def team_table(teams: @teams)
		if teams
			pcount = !(@user || device == "mobile")
			title = (@rdx == 1 || @user ? [ { kind: :normal, value: Season.label(:short) } ] : [])
			title << { kind: :normal, value: Team.label }
			unless device == "mobile"
				title << { kind: :normal, value: Category.label }
				title << { kind: :normal, value: Division.label }
			end
			if pcount
				title << { kind: :normal, value: Team.term(:athlete, :short) }
				trow = { url: "#", items: [ item.gap(cols: 2), { kind: :bottom, value: Stat.fld(:total, :short) } ] }
				tcnt = []	# total athletes
			end
			title << item.button({ kind: :add, url: new_path_for(@club, :team, season_id: @season.id), frame: :modal }) if @policy.create?

			rows = Array.new
			teams.each { |team|
				url = user_in_club?(team.club) ? path_for(team) : request.path
				row = { url:, items: [] }
				row[:items] << { kind: :normal, value: team.season.name, align: :center } if @rdx == 1 || @user
				row[:items] << { kind: :normal, value: team.name }
				unless device == "mobile"
					row[:items] << { kind: :normal, value: team.category.name, align: :center }
					row[:items] << { kind: :normal, value: team.division.name, align: :center }
				end
				if pcount
					cnt = team.athletes.active.pluck(:id)
					tcnt += cnt
					row[:items] << { kind: :normal, value: cnt.count, align: :center }
				end
				row[:items] << item.button({ kind: :delete, url: row[:url], name: team.to_s }) if @policy.destroy?
				rows << row
			}
			if pcount
				trow[:items] << { kind: :normal, value: tcnt.uniq.count, align: :center }
				rows << trow
			end
			{ title:, rows: }
		else
			nil
		end
	end

	# return a TableComponent for the teams given
	def public_team_table(teams: @teams)
		if teams
			title = [ { kind: :normal, value: Team.label } ]
			unless device == "mobile"
				title << { kind: :normal, value: Division.label }
			end
			title += [
				{ kind: :normal, value: Person.fld(:age, :plural) },
				{ kind: :normal, value: Team.term(:athlete, :short) }
			]


			rows = Array.new
			teams.each { |team|
				url = path_for(team, action: :slots, registration: @policy.accepts_registrations?)
				row = { url:, frame: :modal, items: [] }
				row[:items] << { kind: :normal, value: team.name }
				unless device == "mobile"
					row[:items] += [
						{ kind: :normal, value: team.division.name, align: :center }
					]
				end
				row[:items] += [
					{ kind: :normal, value: team.category.birth_years, align: :center },
					{ kind: :normal, value: team.athletes.active.count, align: :center }
				]

				rows << row
			}
			{ title:, rows: }
		else
			nil
		end
	end

	# return jump links for a team
	def team_links
		links = []

		links << item.button({ kind: :jump, symbol: UI.symbol_hash(:athlete, namespace: @team&.sport&.name), url: path_for(@team, action: :roster), label: Team.term(:roster) }, align: :center) if @policy.roster?
		links << item.button({ kind: :jump, symbol: :target, url: path_for(@team, action: :targets), label: Target.label(:plural) }, align: :center) if @policy.targets?
		links << item.button({ kind: :jump, symbol: :plan, url: path_for(@team, action: :plan), label: Team.fld(:plan) }, align: :center) if @policy.plan?
		links << item.button({ kind: :jump, symbol: :timetable, url: path_for(@team, action: :slots), label: Calendar::Slot.label(:plural), frame: :modal }, align: :center)

		[ links ]
	end

	# fields to edit team targets -- REQUIRES form to be passed!!
	def team_targets_form(form)
		[
			[ item.top_cell(Target.t_path(:focus, :values, :defense), cols: 2) ],
			[ targets_form_partial(form, focus: 2, cols: 2)	],
			ind_col_toprow,
			[
				targets_form_partial(form, aspect: 1, focus: 2),
				targets_form_partial(form, aspect: 2, focus: 2)
			],
			item.gap_row(),
			[ item.top_cell(Target.t_path(:focus, :values, :offense), cols: 2) ],
			[ targets_form_partial(form, focus: 1, cols: 2)	],
			ind_col_toprow,
			[
				targets_form_partial(form, aspect: 1, focus: 1),
				targets_form_partial(form, aspect: 2, focus: 1)
			]
		]
	end

	# return team target fields to be shown
	def team_targets_show
		[
			[ item.top_cell(Target.t_path(:focus, :values, :defense), cols: 2) ],
			[ target_content(@t_d_gen, cols: 2) ],
			ind_col_toprow,
			[ target_content(@t_d_ind), target_content(@t_d_col) ],
			item.gap_row(cols: 2),
			[ item.top_cell(Target.t_path(:focus, :values, :offense), cols: 2) ],
			[ target_content(@t_o_gen, cols: 2) ],
			ind_col_toprow,
			[ target_content(@t_o_ind), target_content(@t_o_col) ]
		]
	end

	def team_plan_accordion(form: nil)
		[ [ { kind: :accordion, title: nil, objects: plan_accordion(form:) } ] ]
	end

	# fields for team time-slots view
	def team_slots
		res  = [ [
			item.gap,
			item.symbol(:timetable, { size: "30x30" }),
			{ kind: :side_cell, value: Calendar::Slot.label(:plural), align: :left }
		] ]
		@team.slots.order(:wday).each do |slot|
			res << [ item.gap(1), item.gap(1), item.string(slot.to_s) ]
		end
		res << [ item.gap(1), { kind: :icon_label, symbol: :location, label: @team.slots.first.court, cols: 2 } ]
	end

	# return FieldComponent for team view title
	def team_header(title:, cols: nil, search: nil, edit: nil)
		clubid = @club&.id || @team&.club.id
		res    = UI.header_start(icon: (user_in_club?(@team&.club) ? @club&.logo : symbol_hash(:team)), title:, cols:)
		if search
			s_id = @team&.season_id || @season&.id || session.dig("team_filters", "season_id")
			res << [ { kind: :search_collection, key: :season_id, options: Season.real.order(start_date: :desc), value: s_id } ]
			res.last.first[:filter] = { key: :club_id, value: clubid }
		elsif edit && @policy.edit?
			res << [ { kind: :text_box, key: :name, value: @team.name, placeholder: @team.label, mandatory: { length: 3 }, cols: } ]
			res << [
				item.symbol(:calendar, align: :right),
				{ kind: :select_collection, key: :season_id, options: Season.real, value: @team.season_id },
				{ kind: :label_checkbox, label: Team.fld(:locked), key: :locked, value: @team.locked, right: true }
			]
			res.last.first[:filter] = { key: :club_id, value: clubid, cols: }
		elsif @team
			variant = @team.accepts_registrations? ? :unlocked : :locked
			res    += [
				[ item.label(@team.category.name) ],
				[
					item.symbol(:lock, { variant:, title: Registration.val(variant) }, align: :center),
					{ kind: :text, value: "#{@team.division.name} (#{@team.season.name})" }
				]
			]
		else # user teams index
			res << [ { kind: :subtitle, value: current_user.s_name } ]
		end
		res
	end

	private
		# common toprow for ind/col headers
		def ind_col_toprow
			[
				item.top_cell(Target.t_path(:aspect, :values, :individual_long)),
				item.top_cell(Target.t_path(:aspect, :values, :collective_long))
			]
		end

		# return html multiline text for strings
		def target_content(targets, form: nil, cols: nil)
			if form
				targets_form_partial(form, month: targets[:month], aspect: targets[:aspect], focus: targets[:focus], cols:)
			else # just view
				tgts = targets[:tgts].map { |tgt| { text: tgt.to_s,	status: tgt.status } }
				{ kind: :targets, class: "border px-1 py-1 align-top", targets: tgts, cols: }
			end
		end

		# target form partial wrapper
		def targets_form_partial(form, month: 0, aspect: 0, focus: 0, cols: nil)
			{
				kind: :partial,
				partial: "targets_form",
				locals: { form:, month:, aspect:, focus: },
				cols:,
				class: "border px-1 py-1 align-top"
			}
		end

		# team roster table helpers
		def team_roster_header
			title = [
				{ kind: :normal, value: Assignment.fld(:number, :short), align: :center },
				{ kind: :normal, value: Person.fld(:name), cols: 2 },
				{ kind: :normal, value: Person.fld(:age), align: :center },
				{ kind: :normal, value: Person.fld(:phone_short), align: :center },
				{ kind: :normal, value: Person.fld(:photos_short), align: :center },
				{ kind: :normal, value: Assignment.fld(:status_short) }
			]

			# TODO - redesign the athlete addition logic completely for 2.0
			title << item.button(
				{
					kind: :add,
					url: new_club_team_assignment_path(@club, @team, kind: :athlete),
					frame: :modal
				}
			)	if @policy.edit_roster?

			title
		end

		def team_roster_row(athlete)
			row = { url: path_for(athlete, kind: :athlete), frame: :modal, items: [] }
			row[:items] += [
				{ kind: :normal, value: athlete.number, align: :center },
				item.icon(athlete.avatar, align: :center),
				{ kind: :normal, value: athlete.to_s(style: 0) },
				{ kind: :normal, value: athlete.age, align: :center },
				{ kind: :contact, phone: athlete.phone, device: device },
				item.symbol((athlete.all_pics? ? :yes : :no), align: :center, class: "border"),
				participation_status_field(athlete, f_opts: { align: :center, class: "align-top border" })
			]
			row
		end

		# return accordion for team targets
		def plan_accordion(form: nil)
			plan = Array.new
			@targets.each do |tgts|
				item = {}
				item[:url]     = "#"
				item[:head]    = tgts[:month]
				item[:content] = FieldsComponent.new(plan_month(tgts, form:))
				plan << item
			end
			plan
		end

		def plan_month(tgts, form:)
			lcls  = "text-indigo-900 font-semibold border px-1 py-1"
			month = tgts[:i]
			[
				[
					item.gap,
					{ kind: :text, value: Target.t_path(:focus, :values, :defense), align: :center, class: lcls },
					{ kind: :text, value: Target.t_path(:focus, :values, :offense), align: :center, class: lcls }
				],
				[
					{ kind: :side_cell, value: Target.t_path(:aspect, :values, :individual_short), align: :center },
					target_content({ month:, aspect: 1, focus: 2, tgts: tgts[:t_d_ind] }, form:),
					target_content({ month:, aspect: 1, focus: 1, tgts: tgts[:t_o_ind] }, form:)
				],
				[
					{ kind: :side_cell, value: Target.t_path(:aspect, :values, :collective_short), align: :center },
					target_content({ month:, aspect: 2, focus: 2, tgts: tgts[:t_d_col] }, form:),
					target_content({ month:, aspect: 2, focus: 1, tgts: tgts[:t_o_col] }, form:)
				]
			]
		end
end
