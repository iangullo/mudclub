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

# app/controllers/organization/sports_controller.rb
# ================================================
# Management of MudClub server sports
# ================================================
class SportsController < ApplicationController
	before_action :set_sport

	# Sport index for mudclub admins
	def index
		@policy = check_policy!(SportPolicy)

		title = helpers.server_header(subtitle: Sport.label(:plural))
		table = helpers.sports_table
		create_index(title:, table:, retlnk: server_path)
	end

	# View sport details
	def show
		@policy = check_policy!(SportPolicy, record: @sport)

		@fields = create_fields(helpers.sports_show)
		@submit = create_submit(close: :back, submit: nil, retlnk: back_link(default: sports_path(rdx: @rdx)))
	end

	# Cannot create new sports yet
	def new
		@policy = check_policy!(SportPolicy)

		redirect_to path_for(@sport), data: { turbo_action: "replace" }
	end

	# Cannot edit Sports yet
	def edit
		@policy = check_policy!(SportPolicy, record: @sport)

		redirect_to path_for(@sport), data: { turbo_action: "replace" }
		# @fields = create(helpers.sports_form(title: Sport.act(:edit))) # rubocop:disable Layout/CommentIndentation
  	# @submit = create_submit # rubocop:disable Layout/IndentationStyle
	end

	# Cannot create new sports yet
	def create
		@policy = check_policy!(SportPolicy)

		redirect_to path_for(@sport), data: { turbo_action: "replace" }
	end

	# Cannot update Sports yet
	def update
		@policy = check_policy!(SportPolicy, record: @sport)

		redirect_to path_for(@sport), data: { turbo_action: "replace" }
	end

	# CANNOT Remove a sport yet
	def destroy
		@policy = check_policy!(SportPolicy, record: @sport)

		redirect_to sports_path(rdx: @rdx), data: { turbo_action: "replace" }
	end

	# View sport rules
	def rules
		@policy = check_policy!(SportPolicy, record: @sport)

		fields  = helpers.sport_rules_header(@sport.generic.fld(:rules))
		fields += helpers.sports_rules
		@fields = create_fields(fields)
		@submit = create_submit(submit: nil)
	end

	private
		# prepare a form to edit/create a Sport
		def prepare_form(action)
			@fields = create_fields(helpers.sports_form(title: Sport.act(action)))
			@submit = create_submit(retlnk: back_link)
		end

		# Use callbacks to share common setup or constraints between actions.
		def set_sport
			@sport  = Sport.fetch(params[:id].presence)
		end

		# Only allow a list of trusted parameters through.
		def sport_params
			params.require(:sport).permit(:name, :rdx, :retlnk)
		end
end
