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

# app/helpers/documents_helper.rb
# ================================================
# View helpers to handle documents
# ================================================
module DrillsHelper
	# return title FieldComponent definition for edit/new
	def drill_form_data
		[
			[ item.label("#{Target.label(:plural)}:") ],
			[
				{ kind: :nested_form, model: "draft_drill", key: :drill_targets, child: -> { Training::DraftDrillTarget.new(priority: @draft.drill_targets.count+1) }, row: "target_row", cols: 2 }
			],
			[
				{ kind: :text_box, key: :material, size: 40, value: @draft.material, label: "#{Training::Drill.fld(:material)}:" }
			],
			[
				{ kind: :text_area, key: :description, size: 40, lines: 2, value: @draft.description, label: "#{Training::Drill.fld(:description_short)}:" }
			]
		]
	end

	# Definition of fields for modal editing of step diagrams
	def drill_form_diagram(step = @step, form = nil)
		DiagramComponent.new(court: step.draft_drill.court_key, svgdata: step&.svgdata, form:)
	end

	# dropdown button definition to create a new Event
	def drill_form_diagram_button(step = @step, form: nil)
		if step.is_a?(DraftStep) # new step diagram
			step_id = step&.id&.to_i
			order   = step&.order&.to_i
			if step.diagram.attached?
				InputBoxComponent.new({ kind: :image_box, value: step.diagram, width: "250", height: "250" }, form:)
			elsif step.has_svg?
				ButtonComponent.new(kind: :edit, url: draft_path(:edit_diagram, step_id:, order:), title: Training::Step.act(:edit_diagram), label: "", size: "50x50", i_class: "max-h-10 max-w-10 m-1")
			else
				button = { kind: :add, name: "add-diagram", options: [] }
				button[:options] << { label: Training::Step.act(:edit_diagram), url: draft_path(:edit_diagram, step_id:, order:), data: { turbo_frame: :modal } }
				button[:options] << { label: UI::Status.msg(:no_file), url: draft_path(:load_diagram, step_id:, order:), data: { turbo_frame: :modal } }
				DropdownComponent.new(button)
			end
		else
			nil
		end
	end

	def drill_form_diagram_file(step = @step, form: nil)
		value = step.diagram.value || @draft.court_img
		[ [ { kind: :image_box, key: :diagram, width: "640", height: "auto", value: } ] ]
	end

	# returng FieldComponent to edit drill explanation
	def drill_form_explain
		[ [ { kind: :rich_text_area, key: :explanation, align: :left } ] ]
	end

	# return title FieldComponent definition for edit/new
	def drill_form_playbook(playbook:)
		[ [ item.upload_button(:playbook, "Playbook", playbook.filename, symbol: drill_symbol(variant: "playbook", size: "20x20")) ] ]
	end

	# return title FieldComponent definition for drill steps form
	def drill_form_steps
		res = [
			[ item.label("#{Training::Step.label(:plural)}:") ],
			[
				{ kind: :nested_form,
					model: "draft_drill",
					key: :steps,
					child: -> { @draft.new_step_placeholder },
					row: "step_row" }
			]
		]
		res
	end

	# return title FieldComponent definition for edit/new
	def drill_form_tail
		author  = @draft&.author || u_person
		authors = (@policy.create? && u_club ? u_club.coach_list : [])
		auth_in = authors.pluck(:id).include?(author.id)
		authors << { id: author.id, name: author.s_name } unless auth_in

		res = [
			[
				item.label("#{@draft.sport.specific.term(:skill, :plural)}:"),
				item.gap,
				item.label("#{Training::Drill.fld(:author)}:", class: "mr-2")
			],
			[
				{ kind: :nested_form, model: "draft_drill", key: :skills, child: -> { Training::Skill.new }, row: "skill_row" },
				item.gap
			]
		]
		if auth_in && authors.size > 1
			res.first << { kind: :select_collection, key: :author_id, options: authors, value: author.id }
		else
			res.first << { kind: :text, value: author.s_name }
			res.first << item.hidden_input(:author_id, author.id)
		end
		res
	end

	# return title FieldComponent definition for edit/new
	def drill_form_header(title:)
		res = drill_header(title:)
		res << [ { kind: :text_box, key: :name, placeholder: Training::Drill.val(:default), value: @draft.name, mandatory: { length: 3 }, size: 31, cols: 3 } ]
		res << [
			item.gap,
			{ kind: :text_box, key: :category, options: Training::DrillCategory.list(sport: @draft.sport), value: @draft.category&.name, placeholder: Training::DrillCategory.val(:default), mandatory: { length: 3 } },
			item.gap(2),
			{ kind: :select_box, key: :court_mode, options: drill_court_list, value: @draft.court_key }
		]
	end

	# return table for @drills TableComponent
	def drill_table(drills: @drills)
		track = { s_url: drills_path(rdx: @rdx), s_filter: "drill_filters" }
		title = [
			{ kind: :normal, value: Training::Drill.fld(:kind, :short), align: "center", sort: (session.dig("drill_filters", "category_id") == "category_id"), order_by: "category_id" },
			{ kind: :normal, value: Season.label(:short), sort: (session.dig("drill_filters", "season_id") == "season_id") },
			{ kind: :normal, value: Training::Drill.fld(:name), sort: (session.dig("drill_filters", "name") == "name"), order_by: "name" }
		]
		title += [
			{ kind: :normal, value: Training::Drill.fld(:author), align: "center", sort: (session.dig("drill_filters", "author_id") == "author_id"), order_by: "author_id" },
			{ kind: :normal, value: Target.label(:plural) }
			# {kind: :normal, value: Training::Task.label(:plural)} # rubocop:disable Layout/CommentIndentation
		] unless device=="mobile"

		title << item.button({ kind: :add, url: new_drill_path(rdx: @rdx), frame: "_top" }) if @policy.new?

		{ track:, title:, rows: drill_rows(drills:) }
	end

	# specific search bar to search through drills
	def drill_search_bar(search_in:, task_id: nil, scratch: nil, cols: nil)
		session.delete("drill_filters") if scratch
		skind  = Training::Task.find_by(id: task_id)&.drill&.category_id || session.dig("drill_filters", "category_id")
		fields = [
			{ kind: :search_select, key: :category_id, blank: Training::DrillCategory.label, value: skind, options: Training::DrillCategory.options(sport: @sport) }
		]
		fields << { kind: :search_select, key: :season_id, placeholder: Season.label, value: session.dig("drill_filters", "season_id"), options: Season.list } unless @task
		fields += [
			{ kind: :search_text, key: :name, placeholder: Training::Drill.fld(:name), value: session.dig("drill_filters", "name"), size: 10 },
			{ kind: :search_text, key: :skill, placeholder: Training::Skill.label, size: 14, value: session.dig("drill_filters", "skill") }
		]
		fields << item.hidden_input(:task_id, task_id) if task_id
		[ { kind: :search_box, url: search_in, fields: fields, cols: } ]
	end

	# return title FieldComponent definition for drill show
	def drill_show_header(title: Training::Drill.label)
		res = drill_header(title:, subtitle: "#{@drill.category.name} - #{@drill.court_name}")
		if @drill.playbook.attached?
			res.first << item.button({
				kind: :link,
				align: "right",
				symbol: drill_symbol(:drill, variant: "playbook", size: "20x20"),
				url: rails_blob_path(@drill.playbook, disposition: "attachment"),
				label: "Playbook"
			})
		end
		res.last << item.pdf_button(path_for(@drill, format: :pdf))
		res
	end

	# return title FieldComponent definition for drill show
	def drill_show_intro
		res  = [
			[
				item.label("#{Target.label(:plural)}:", class: "mr-2"),
				{ kind: :lines, class: "align-top", value: @drill.drill_targets }
			]
		]
		res << [
			item.label("#{Training::Drill.fld(:material)}:", class: "mr-2"),
			{ kind: :string, value: @drill.material }
		]
		res << [
			item.label("#{Training::Drill.fld(:description_short)}:", class: "mr-2"),
			{ kind: :string, value: @drill.description }
		]
	end

	# return title FieldComponent definition for drill show - DEPRECATED
	def drill_show_explain
		[ [ { kind: :action_text, value: @drill.step_explanation&.body&.to_s } ] ]
	end

	# return FieldComponent definition for drill steps view
	def drill_show_steps
		return [ [] ] if @drill.steps.empty?

		# return a special component
		[ [ { kind: :steps, steps: @drill.steps, court: @drill.court_key } ] ]
	end

	# return tail Field Component definition for drill show
	def drill_show_tail
		res = [
			[
				item.label("#{@drill.sport.specific.term(:skill, :short)}:", class: "mr-2"),
				{ kind: :string, value: @drill.print_skills }
			]
		]
		if @drill.versions.size > 1 and @policy.edit?
			res.last << item.gap(rows: 2)
			res.last << item.button(
				{
					kind: :link,
					symbol: drill_symbol(variant: "versions"),
					label: Drill.fld(:versions),
					url: versions_drill_path,
					frame: :modal
				},
				rows: 2
			)
		end
		res << [
			item.label("#{Training::Drill.fld(:author)}:", class: "mr-2"),
			{ kind: :string, value: @drill.author.s_name }
		]
	end

	# return icon and top of fields definition
	def drill_header(title:, subtitle: nil, rows: nil, cols: nil)
		UI.header_start(icon: drill_symbol, title:, subtitle:, rows:, cols:)
	end

	# return title FieldComponent definition for drill show
	def drill_versions_header
		UI.header_start(icon: drill_symbol(variant: "versions"), title: @drill.name, subtitle: Training::Drill.fld(:versions))
	end

	# create table for drill versions
	def drill_versions_table
		res = [ [
			item.top_cell(Calendar::I18n.fld(:date)),
			item.top_cell(Training::Drill.fld(:author)),
			item.top_cell(I18n.t("version.changes.many"))
		] ]
		@drill.versions.each { |d_ver|
			v_user = User.find_by(id: d_ver.whodunnit)
			res << [
				{ kind: :string, value: d_ver.created_at.localtime.strftime("%Y/%m/%d %H:%M"), align: "center", class: "border px-1 py-1" },
				{ kind: :string, value: v_user ? v_user.s_name : "", align: "center", class: "border px-1 py-1" },
				{ kind: :string, value: version_changes(d_ver), class: "border px-1 py-1" }
			]
		}
		res
	end

	private
		# get the table rows for @drills
		def drill_rows(drills:)
			rows = Array.new
			drills.each { |drill|
				row = { url: path_for(drill), items: [] }
				row[:items] << { kind: :normal, value: drill.category.name, align: "center" }
				row[:items] << { kind: :normal, value: drill.season_string }
				row[:items] << { kind: :normal, value: drill.name }
				unless device == "mobile"
					row[:items] << { kind: :normal, value: drill.coach.s_name, align: "center" }
					row[:items] << { kind: :lines, value: drill.print_targets }
				end
				# row[:items] << {kind: :normal, value: Training::Task.where(drill_id: drill.id).count, align: "center"}
				row[:items] << item.button({ kind: :delete, url: row[:url], name: drill.name }) if @policy.destroy?
				rows << row
			}
			rows
		end

		# list of possible court types for select box configuration
		def drill_court_list
			@draft.sport.specific.court_modes.option_list
		end

		def drill_symbol(concept = :drill, variant: "default", size: nil)
			UI.symbol_hash(concept, namespace: @drill&.sport&.name || "sport", variant:, size:)
		end

		# return a short definition of version changes
		def version_changes(d_ver)
			d_vch = nil
			d_ver.changeset.each_key { |key|
				keyst = I18n.t("training.version.changes.#{key}")
				d_vch = (d_vch ? "#{d_vch}, #{keyst}" : "#{keyst}") unless key=="updated_at"
			}
			d_vch ? d_vch : I18n.t("training.version.changes.unknown")
		end
end
