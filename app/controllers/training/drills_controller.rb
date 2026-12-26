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
# Management of drills/plays stored in the server

# app/controllers/training/drills_controller.rb
# ================================================
# handle calls to acccess Training::Drills
# ================================================
class Training::DrillsController < ApplicationController
	include Filterable
	include PdfGenerator
	include DraftWorkflow

	before_action :set_live_drill, only: %i[show edit destroy versions]
	before_action :set_draft_drill, only: %i[new edit update_draft discard_draft edit_diagram load_diagram update_diagram]
	before_action :set_draft_step,  only: %i[edit_diagram load_diagram update_diagram]
	before_action :set_paper_trail_whodunnit
	before_action :authorize_draft, only: %i[update_draft discard_draft edit_diagram load_diagram update_diagram]

	# GET /drills
	def index
		@policy = check_policy!(Training::DrillPolicy)
		title   = helpers.drill_header(title: Training::Drill.label(:plural))
		title  << helpers.drill_search_bar(search_in: drills_path)
		@drills = filter!(Training::Drill)
		page    = paginate(@drills, 2.3)
		table   = helpers.drill_table(drills: page)
		create_index(title:, table:, page:, retlnk: back_link)
	end

	# GET /drills/:id
	def show
		@policy = check_policy!(Training::DrillPolicy, record: @drill)

		respond_to do |format|
			@intro = create_fields(helpers.drill_show_intro)
			@steps = create_fields(helpers.drill_show_steps)
			@tail  = create_fields(helpers.drill_show_tail)
			title  = helpers.drill_show_header(title: @drill.name)

			format.pdf do
				response.headers["Content-Disposition"] = "attachment; filename=drill.pdf"
				pdf = drill_to_pdf(title)
				send_data pdf.render(filename: "#{@drill.name}.pdf", type: "application/pdf")
			end

			format.html do
				@title  = create_fields(title)
				submit  = edit_path_for(@drill) if @policy.edit?
				@submit = create_submit(close: :back, retlnk: back_link(default: index_path_for(@drill)), submit:)
				render :show
			end
		end
	end

	# GET /drills/new
	def new
		@policy = check_policy!(Training::DrillPolicy)

		@sport ||= @club&.sports&.first || Sport.first
		prepare_draft_form(:new)
		render :edit
	end

	# GET /drills/:id/edit
	def edit
		@policy = check_policy!(Training::DrillPolicy, record: @drill)

		prepare_draft_form(:edit)
		render :edit
	end

	# PATCH /draft_drills/:id/save_draft
	def update_draft
		update_draft!(draft_drill_params)

	rescue ActiveRecord::RecordInvalid
		prepare_draft_form(@draft.published? ? :edit : :new)
		render :edit, status: :unprocessable_entity
	end

	# POST /draft_drills/:id/discard_draft
	def discard_draft
		discard_draft!(fallback_path: drills_path(rdx: @rdx))
	end

	# DELETE /drills/1 or /drills/1.json
	def destroy
		@policy = check_policy!(Training::DrillPolicy, record: @drill)

		d_name = @drill.name
		@drill.destroy
		respond_to do |format|
			a_desc = "#{Training::Drill.msg(:deleted)} '#{d_name}'"
			register_action(:deleted, a_desc)
			format.html { redirect_to drills_path(rdx: @rdx), notice: helpers.flash_message(a_desc), data: { turbo_action: "replace" } }
			format.json { head :no_content }
		end
	end

	# GET /draft_drills/:id/edit_diagram?order=X
	def edit_diagram
		return redirect_to(draft_path, data: { turbo_action: "replace" }) unless @step

		@title  = create_fields(
			helpers.drill_header(
				title: @draft.name,
				subtitle: Training::Step.act(:edit_diagram) + " ##{@step.order}"
			)
		)
		@editor = helpers.drill_form_diagram(@step)
		@submit = create_submit(retlnk: draft_path, frame: :modal)
	end

	# GET /draft_drills/:id/load_diagram?order=X
	def load_diagram
		return redirect_to(draft_path, data: { turbo_action: "replace" }) unless @step

		@fields  = create_fields(
			helpers.drill_header(
				title: @draft.name,
				subtitle: Training::Step.act(:load_diagram) + " ##{@step.order}"
			)
		)
		@loader = create_fields(helpers.drill_form_diagram_file(@step))
		@submit = create_submit(retlnk: draft_path, frame: :modal)
	end

	# PATCH /draft_drills/:id/update_diagram?order=X
	def update_diagram
		return redirect_to(draft_path, data: { turbo_action: "replace" }) unless @step

		diagfile = diagram_params[:diagram].presence
		updated =
			if diagfile
				@step.update(diagram: diagfile)
			else
				raw_data = diagram_params[:svgdata].to_s.strip
				parsed   = raw_data.present? ? JSON.parse(raw_data) : nil
				parsed && @step.update(svgdata: parsed)
			end

		if updated
			redirect_to draft_path,
				notice: "#{Training::Step.fld(:diagram)} ##{@step.order} #{UI::Status.msg(:saved)}",
				data: { turbo_action: "replace" }
		else
			redirect_to draft_path,
				notice: helpers.flash_message(UI::Status.msg(:no_data)),
				status: :unprocessable_entity,
				data: { turbo_action: "replace" }
		end
	end

	# GET /drills/:id/versions
	def versions
		@policy = check_policy!(Training::DrillPolicy, record: @drill)
		@header = create_fields(helpers.drill_versions_header)
		@table  = create_fields(helpers.drill_versions_table)
		@submit = create_submit(submit: nil)
	end

	private
		def authorize_draft
			@policy = check_policy!(Training::DrillPolicy, record: draft_policy_record)
		end

		def drill_to_pdf(header)
			footer = "#{Training::Drill.label(:author)}: #{@drill.author.email}"
			pdf    = pdf_create(header:, footer:)
			pdf_label_text(label: Training::Drill.fld(:description), text: @drill.description) if @drill.description.present?
			pdf_label_text(label: Training::Target.label(:plural), text: @drill.print_targets(array: false))
			pdf_separator_line
			pdf_label_text(label: @drill.sport.specific.term(:skill, :plural), text: @drill.print_skills)
			pdf_separator_line
			@drill.steps.each do |step|
				pdf_rich_text(step.explanation) if step.explanation.present?
				pdf_separator_line
			end
			pdf
		end

		def prepare_draft_form(action)
			@fields    = create_fields(helpers.drill_form_header(title: Training::Drill.act(action)))
			@court     = @draft.court_key
			@playbook  = create_fields(helpers.drill_form_playbook(playbook: @draft.playbook))
			@formdata  = create_fields(helpers.drill_form_data)
			@formsteps = create_fields(helpers.drill_form_steps)
			@formtail  = create_fields(helpers.drill_form_tail)
			@skills    = Training::Skill.list
			s_size     = 10
			@skills.each { |skill| s_size = skill.length if skill.length > s_size }
			@s_size    = s_size - 3
			retlnk     = draft_path(action: :discard_draft)
			close      = :discard
			submit     = { kind: :save, name: :continue_to, value: :publish_draft }
			@submit    = create_submit(close:, submit:, retlnk:)
		end

		def set_draft_drill
			@draft =
				case action_name
				when "new"
					Training::DraftDrill.create!(
						sport: SportResolver.new(
							user: current_user, params:, session:
							).resolve || Sport.first,
						author: u_person
						)
				when "edit"
					build_or_find_draft(@drill)
				else
					Training::DraftDrill.find(params[:draft_id])
				end
		end

		def set_draft_step
			return unless @draft
		  return unless params[:order].present?

			@step = @draft.steps.find_by(order: params[:order])
		end

		def set_live_drill
			@drill = Training::Drill.find(params[:id])
		end

		# The diagram editor form is built on the draft (form_with model: @draft),
		# so the SVG / uploaded-file fields submit under `draft_drill`. Kept as a
		# separate method from #draft_drill_params because it permits a different
		# slice — the diagram editor never touches name/material/etc.
		def diagram_params
				params.require(Training::DraftStep.model_name.param_key).permit(:diagram, :svgdata)
		end

		def draft_drill_params
			params.require(Training::DraftDrill.model_name.param_key).permit(
				:author_id, :name, :category, :court_mode, :description,
				:material, :order, :playbook,
				skills: [],
				skill_ids: [],
				skills_attributes: [ :id, :concept, :_destroy ],
				steps_attributes: [ :id, :order, :diagram, :svgdata, :explanation, :_destroy ],
				targets: [],
				target_ids: [],
				drill_targets_attributes: [
						:id, :priority, :drill_id, :target_id, :_destroy,
						target_attributes: [ :id, :aspect, :focus, :concept ]
					]
			)
		end

		# Only allow a list of trusted search parameters through.
		def drill_params
			params.require(:drill).permit(
				:name, :category_id, :season_id, :skill_id,
			)
		end
end
