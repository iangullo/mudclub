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
# app/controllers/concerns/draft_workflow.rb
#
# Handle Draft object actions in a consistent way
#
# Contract:
#   Including controllers must assign @draft before invoking the workflow
#   helpers.
#
module DraftWorkflow
	extend ActiveSupport::Concern

	private

	def build_or_find_draft(object = nil)
		if params[:draft_id]
			object.draft_class.find(params[:draft_id])
		elsif object
			object.build_draft!(author: u_person)
		end
	end

	def draft_notice(action, modified: false)
		msg = UI::Message.msg(action)

		if modified
			msg += " '#{@draft.name}'"
			helpers.flash_message(msg, :success)
		else
			msg = UI::Status.msg(:no_data) unless action == :draft_discarded
			helpers.flash_message(msg, :info)
		end
	end

	def draft_policy_record
		@draft.published || @draft
	end

	def discard_draft!(fallback_path:)
		url    = @draft.published? ? path_for(@draft.published) : fallback_path
		notice = draft_notice(:draft_discarded)
		@draft.discard!
		redirect_to url, notice:, data: { turbo_action: "replace" }
	end

	def publish_draft!(modified:)
		published = @draft.publish!
		@draft.discard!
		url = path_for(published)
		notice = draft_notice(:draft_published, modified:)
		redirect_to url, notice:, data: { turbo_action: "replace" }
	end

	def update_draft!(attrs, default_action: :edit)
		@draft.rebuild(attrs)
		@draft.save! if (modified = @draft.modified?)

		continue_to = params[:continue_to]
		data        = { turbo_action: "replace" }

		if continue_to == "publish_draft"
			publish_draft!(modified:)
		elsif continue_to.present?
			redirect_to continue_to, data:
		else
			redirect_to draft_path(action: default_action),
									notice: draft_notice(:draft_saved, modified:),
									data:
		end
	end
end
