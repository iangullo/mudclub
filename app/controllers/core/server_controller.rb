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

# app/controllers/core/server_controller.rb
# ================================================
# Management of MudClub server for admins
# ================================================
class ServerController < ApplicationController
	before_action :authorize_server!

	def about
		@header = create_fields(helpers.server_about_header)
		@fields = create_fields(helpers.server_about_fields)
		@submit = create_submit(submit: nil)
	end

	def show
		@title  = create_fields(helpers.server_header)
		@fields = create_fields(helpers.server_show_fields)
	end

	def edit
		@header  = create_fields(helpers.server_edit_header)
		options  = helpers.server_edit_accordion
		@options = AccordionComponent.new(**options)
		@submit  = create_submit(retlnk: server_path)
	end

	def update
		if Server.rebuild!(server_params)
			notice = helpers.flash_message(Server.msg(:updated), "success")
			status = :see_other
		elsif Server.last_errors.any?
			notice = helpers.flash_message(Server.last_errors.to_sentence, "error")
			status = :unprocessable_entity
		else
			notice = helpers.flash_message(Server.msg(:no_change), "info")
			status = :see_other
		end

		respond_to do |format|
			format.html         { redirect_to server_path, notice:, status:, data: { turbo_action: "replace" } }
			format.turbo_stream { redirect_to server_path, notice:, status: :ok }
			format.json         { status == :unprocessable_entity ? render(json: { errors: Server.last_errors }, status: :unprocessable_entity) : render(:show, status: :ok, location: server_path) }
			format.any          { redirect_to server_path, notice: }
		end
	end

	def log
		actions = UserAction.logs.includes(user: :person)
		title   = helpers.server_header(icon: { concept: :actions, size: "50x50" }, subtitle: Server.fld(:log))

		unless actions.empty?
			title.last << UI::Item.button({
				kind:   :clear,
				url:    clear_log_server_path,
				method: :delete,
				name:   Server.server_name
			}) if @policy.clear_log?
		end

		page  = paginate(actions, 1.5)
		table = helpers.server_actions_table(actions: page, show_club: true)
		create_index(title:, table:, page:, retlnk: server_path)
	end

	def clear_log
		UserAction.clear
		respond_to do |format|
			a_desc = UserAction.msg(:cleared)
			format.html { redirect_to log_server_path, status: :see_other, notice: helpers.flash_message(a_desc), data: { turbo_action: "replace" } }
			format.json { head :no_content }
		end
	end

	private
		def authorize_server!
			@policy = check_policy!(ServerPolicy)
		end

		def server_params
			@server_params ||= params.require(:server).permit(
				*Server::REGULAR_OPTS,
				*Server::BOOLEAN_OPTS,
				enabled_modules: []
			)
		end
end
