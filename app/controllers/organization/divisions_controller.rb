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

# app/controllers/organization/divisions_controller.rb
# ================================================
# Management of MudClub server sport divisions
# ================================================
class DivisionsController < ApplicationController
	before_action :set_sport
	before_action :set_division, only: %i[ show edit update destroy ]

	# GET /divisions or /divisions.json
	def index
		@policy = check_policy!(DivisionPolicy)

		@divisions = Division.for_sport(@sport.id)
		title = helpers.division_header(title: Division.label(:plural))
		table = helpers.division_table
		create_index(title:, table:)
	end

	# GET /divisions/1 or /divisions/1.json
	def show
		@policy = check_policy!(DivisionPolicy, record: @division)

		@fields = create_fields(helpers.division_show)
		@submit = create_submit(submit: @policy.edit? ? edit_path_for(@division, owner: @sport.generic) : nil)
	end

	# GET /divisions/new
	def new
		@policy = check_policy!(DivisionPolicy)

		@division = @sport.divisions.build
		prepare_form(:create)
	end

	# GET /divisions/1/edit
	def edit
		@policy = check_policy!(DivisionPolicy, record: @division)

		prepare_form(:edit)
	end

	# POST /divisions or /divisions.json
	def create
		@policy = check_policy!(DivisionPolicy)

		@division = Division.new(sport_id: @sport.id)
		respond_to do |format|
			@division.rebuild(division_params)
			if @division.save
				a_desc = "#{Division.msg(:created)} '#{@division.name}'"
				retlnk = path_for(@sport.generic)
				register_action(:created, a_desc, url: path_for(@division, owner: @sport.generic, rdx: 2), modal: true)
				format.html { redirect_to retlnk, notice: helpers.flash_message(a_desc, "success"), data: { turbo_action: "replace" } }
				format.json { render :index, status: :created, location: retlnk }
			else
				prepare_form(:new)
				format.html { render :new, status: :unprocessable_entity }
				format.json { render json: @division.errors, status: :unprocessable_entity }
			end
		end
	end

	# PATCH/PUT /divisions/1 or /divisions/1.json
	def update
		@policy = check_policy!(DivisionPolicy, record: @division)

		respond_to do |format|
			retlnk = path_for(@sport.generic)
			@division.rebuild(division_params)
			if @division.changed?
				if @division.save
					a_desc = "#{Division.msg(:updated)} '#{@division.name}'"
					register_action(:updated, a_desc, url: path_for(@division, owner: @sport.generic, rdx: 2), modal: true)
					format.html { redirect_to retlnk, notice: helpers.flash_message(a_desc, "success"), data: { turbo_action: "replace" } }
					format.json { render :index, status: :created, location: retlnk }
				else
					prepare_form(:edit)
					format.html { render :edit, status: :unprocessable_entity }
					format.json { render json: @division.errors, status: :unprocessable_entity }
				end
			else
				format.html { redirect_to retlnk, notice: no_data_notice, data: { turbo_action: "replace" } }
				format.json { render :index, status: :ok, location: retlnk }
			end
		end
	end

	# DELETE /divisions/1 or /divisions/1.json
	def destroy
		@policy = check_policy!(DivisionPolicy, record: @division)

		d_name = @division.name
		@division.destroy
		respond_to do |format|
			a_desc = "#{Division.msg(:deleted)} '#{d_name}'"
			register_action(:deleted, a_desc)
			format.html { redirect_to path_for(@sport.generic), status: :see_other, notice: helpers.flash_message(a_desc), data: { turbo_action: "replace" } }
			format.json { head :no_content }
		end
	end

	private
		# prepare elements to edit/create a new division
		def prepare_form(action)
			@fields = create_fields(helpers.division_form(action))
			@submit = create_submit
		end

		# Use callbacks to share common setup or constraints between actions.
		def set_sport
			@sport = Sport.fetch(params[:sport_id])
		end

		def set_division
			@division = Division.find(params[:id])
		end

		# Only allow a list of trusted parameters through.
		def division_params
			params.require(:division).permit(:name, :rdx, :sport_id)
		end
end
