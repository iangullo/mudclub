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

# app/models/training/session/presenter.rb
# ================================================
# helpers to handle presentation of Training::Session objects
# ================================================
class Training::Session::Presenter < ::Calendar::Event::Presenter
	def show_cols = 3

	def created_notice = "#{notice(:created)} #{event.date_string}"
	def deleted_notice = "#{notice(:deleted)} #{event.date_string}"
	def updated_notice(initial, changed:)
		return UI::Status.msg(:no_data) unless changed
		"#{initial} #{event.date_string}"
	end

	# --- show hooks (called from EventsController#show) ---
	def show_fields(policy:, team: nil, cal: nil)
		t = team || self.team
		[ [ UI::Item.field(
			kind: :accordion,
			title: ::Training::Task.label(:plural),
			tail: "#{Stat.fld(:total)}: #{event.work_duration}",
			objects: task_accordion(team: t, policy:, cal:)
		) ] ]
	end

	def show_targets(policy:, team: nil)
		res = [
			[ UI::Item.side_cell(Target.label(:short), rows: 2),
				UI::Item.top_cell(Target.t_path(:focus, :values, :defense_short)),
				UI::Item.field(kind: :lines, value: event.def_targets, cols: 5) ],
			[ UI::Item.top_cell(Target.t_path(:focus, :values, :offense_short)),
				UI::Item.field(kind: :lines, value: event.off_targets, cols: 5) ]
		]
		res << UI::Item.gap_row(cols: 3)
	end

	# training form is header-only; no body fields
	def form_fields(policy:, team: nil, new: false, **) = []

	# --- header (called from Calendar::Event::Presenter#header) ---
	def header_fragments(res:, policy:, user:, form: nil, chart: nil, cols: nil, cal: nil, **)
		item = UI::Item
		res << [ item.subtitle(category.name, cols:) ]
		return res if chart

		if form
			res.last << item.gap
			res << [ item.gap(1), item.string("#{division.name} (#{season.name})", cols: 2) ]
			res.last << workload_button(policy:, cal:, cols: 2, rows: 2, align: :left) if event.id
			res << [ item.gap(1), item.side_cell(event.kind_label, cols: 2, align: :left) ]
			res << item.gap_row(cols: 8)
		elsif policy&.export? && event.id
			res.first[1][:cols] = 4
			res.last << item.pdf_button(path_for(event.generic, format: :pdf))
			res.last << item.gap
			row = []
			row << item.button(copy_button(cal:), align: :left, class: "align-top px-2", rows: 2) if policy&.copy?
			row << item.string("#{division.name} (#{season.name})", cols: 5, align: :left)
			row << workload_button(policy:, cal:, align: :left, rows: 1)
			res << row
			res << [ item.side_cell(event.kind_label, align: :left, cols: 5, class: "align-top") ]
			if policy&.attendance?
				res.last << item.button(
					{
						kind: :link,
						symbol: :attendance,
						label: Calendar::Attendance.label,
						url: event_action_path(:attendance, cal:),
						frame: :modal
					},
					align: :left,
					cols: 2
				)
			end
		elsif user&.is_athlete?
			res << [ item.gap, item.label(user.to_s, cols: 3) ]
		end
		res
	end

	# --- task UX (called from task_* actions) ---

	# Task add/edit/show form header — a compact event header used inside modals.
	def task_header(subtitle: nil, policy: nil, user: nil, cal: nil)
		header(policy:, user:, subtitle:, cols: show_cols, chart: true, cal:, task: true)
	end

	def task_accordion(team:, cal: nil, policy: nil)
		event.tasks.map do |task|
			url = event_action_path(:show_task, cal:, task_id: task.id) if policy.nil? || policy.show_task?
			{
				url:,
				turbo: :modal,
				head: task.headstring,
				content: FieldsComponent.new(task_show(task:, team:, policy:, title: nil))
			}
		end
	end

	def task_show(task:, team:, title: true, policy: nil)
		item = UI::Item
		res  = []
		if title
			res << [
				item.symbol(:drill, { namespace: task.drill.sport&.name || "sport", size: "30x30" }, align: :center),
				item.label(task.drill.name),
				item.gap,
				item.field(kind: :icon_label, symbol: :clock, label: task.s_dur)
			]
		end

		if task.drill.steps.empty?
			res << [ item.field(kind: :text, value: task.drill.description) ]
		else
			res << [ item.field(kind: :steps, steps: task.drill.steps, court: task.drill.court_key) ]
		end

		if task.remarks?
			res << [ item.label(::Training::Task.fld(:remarks)) ]
			res << [ item.field(kind: :action_text, value: task.remarks.body.to_s, size: 28) ]
		end
		res
	end

	def task_form(task:, drill:, drills:, search_in:, cal: nil, rdx: nil)
		item = UI::Item
		[
			event_hidden_inputs(team_id: event.team_id, cal:, rdx:),
			[
				item.top_cell(::Training::Task.fld(:number)),
				item.top_cell(::Training::Drill.label),
				item.top_cell(::Training::Task.fld(:duration, :short))
			],
			[
				item.side_cell(task.order),
				item.field(kind: :select_load, key: :drill_id, url: search_in, options: drills, value: drill&.id),
				item.number_box(key: :duration, min: 1, max: 90, size: 3, value: task.duration)
			],
			[
				item.hidden_input(:task_id, task.id),
				item.hidden_input(:order, task.order)
			]
		]
	end

	def task_form_description(task:)
		return nil unless task.drill
		text = task.drill.explanation.empty? ? task.drill.description : task.drill.explanation
		[ [ UI::Item.string(text) ] ]
	end

	def task_form_remarks(task:)
		[
			[ UI::Item.label(::Training::Task.fld(:remarks)) ],
			[ UI::Item.field(kind: :rich_text_area, key: :remarks, value: task.remarks, size: 28) ]
		]
	end

	# --- workload (pure data — the one body that needs nothing extra) ---
	def workload(name)
		title = "#{event.fld(:workload_by)} "
		data  = {}
		event.tasks.each do |task|
			case name
			when "kind"
				title  += Training::Drill.fld(:kind, :short)
				k       = task.drill.category.name
				data[k] = (data[k] || 0) + task.duration
			when "skill"
				title  += skill_label
				task.drill.skills.each { |s| data[s.concept] = (data[s.concept] || 0) + task.duration }
			end
		end
		{ title:, data: }
	end

	# prepare render as pdf of training session
	def pdf(pdf_context)
		pdf_context.pdf_label_text(
			label: Target.label(:plural),
			text: event.print_targets
		)
		pdf_context.pdf_separator_line(style: "empty")

		event.tasks.each do |task|
			pdf_context.pdf_subtitle(task.headstring)
			pdf_context.pdf_rich_text(task.drill.explanation) if task.drill.explanation&.present?
			pdf_context.pdf_rich_text(task.remarks)           if task.remarks&.present?
			pdf_context.pdf_separator_line(style: "empty")
		end

		pdf_context.pdf_new_page
		pdf_context.pdf_subtitle(Calendar::Attendance.label)
		event.team.athletes.by_number.each do |athlete|
			pdf_context.pdf_label_text(label: athlete.to_s(style: 3), text: "_")
		end
		pdf_context.pdf_separator_line(style: "empty")
		pdf_context.pdf_subtitle(::Training::Task.fld(:remarks))
	end

	private
		def copy_button(cal: nil)
			{
				kind: :action,
				symbol: UI::Item.symbol_hash(:copy, type: :button),
				label: UI::Action.act(:copy),
				url: event_action_path(:copy, cal:),
				frame: :modal
			}
		end

		def skill_label
			sport&.term(:skill) || ::Training::Skill.label
		end

		def workload_button(policy:, cal: nil, cols: 2, rows: 1, align: :center, css: "align-top")
			UI::Item.dropdown(
				{
					kind: :link,
					symbol: :pie,
					label: event.fld(:workload_short),
					name: "show-chart",
					options: [
						{
							label: ::Training::Drill.fld(:kind, :short),
							url: event_action_path(:load_chart, cal:, name: "kind"),
							data: { turbo_frame: :modal }
						},
						{
							label: skill_label,
							url: event_action_path(:load_chart, cal:, name: "skill"),
							data: { turbo_frame: :modal }
						}
					]
				},
				align:, class: css, cols:, rows:
			)
		end
end
