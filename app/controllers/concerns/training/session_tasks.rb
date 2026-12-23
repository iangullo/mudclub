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

# app/controllers/concerns/training/session_tasks.rb
# ================================================
# Handle tasks for MudClub events
# ================================================
module Training
	module SessionTasks
		extend ActiveSupport::Concern

		included do
			before_action :get_task, only: %i[ add_task show_task edit_task ]
		end

		def add_task
			@policy = check_policy!(Calendar::EventPolicy, record: @event)
			prepare_task_form(:add, search_in: event_action_path(:add_task))
		end

		def edit_task
			@policy = check_policy!(Calendar::EventPolicy, record: @event)
			prepare_task_form(:edit, search_in: event_action_path(:add_task, task_id: @task.id))
		end

		def show_task
			@policy = check_policy!(Calendar::EventPolicy, record: @event)

			@fields = create_fields(@event.presenter.task_show(task: @task, team: @event.team, policy: @policy))
			submit  = event_action_path(:edit_task, task_id: @task.id) if @policy.edit_task?
			@submit = create_submit(close: :back, retlnk: :back, submit:)
		end

		private

			def check_task(t_dat)
				return unless t_dat

				@task = t_dat[:task_id].present? ?
					Training::Task.find(t_dat[:task_id]) :
					Training::Task.new(session: @event)
				@task.order    = t_dat[:order].to_i if t_dat[:order]
				@task.drill_id = t_dat[:drill_id] ? t_dat[:drill_id].to_i : params[:task][:drill_id].split("|")[0].to_i
				@task.duration = t_dat[:duration].to_i if t_dat[:duration]
				@task.remarks  = t_dat[:remarks] if t_dat[:remarks]
				@task.save
			end

			def get_task(load_drills: true)
				if params[:event]
					t_param = event_params[:task]
				elsif params[:task]
					tmp     = params[:task][:drill_id]&.split("|")
					t_param = { drill_id: tmp[0], task_id: tmp[1] }
				else
					t_param = params
				end

				@task = t_param[:task_id] ?
					Training::Task.find(t_param[:task_id]) :
					Training::Task.new(session: @event, order: @event.tasks.count + 1, duration: 5)

				return unless load_drills

				@drills = filter!(Training::Drill).pluck(:name, :id, :coach_id)
				@drills = Training::Drill.where(category_id: @task.drill&.category_id).pluck(:name, :id, :coach_id) if @drills.empty? && @task
				@drill  =
					if t_param[:drill_id]
						Training::Drill.find_by(id: t_param[:drill_id])
					elsif @task.drill
						@task.drill
					elsif @drills.any?
						Training::Drill.find_by(id: @drills.first[1])
					end
			end

			def prepare_task_form(action, search_in:)
				scratch      = @task&.id.nil?
				title        = @event.presenter.task_header(subtitle: Training::Task.act(action), policy: @policy, user: current_user, cal: @cal)
				title       << helpers.drill_search_bar(search_in:, task_id: @task&.id, scratch:, cols: 5)
				@title       = create_fields(title)
				@fields      = create_fields(@event.presenter.task_form(
					task: @task, drill: @drill, drills: @drills, search_in:, cal: @cal, rdx: @rdx
				))
				@description = @event.presenter.task_form_description(task: @task)
				@remarks     = create_fields(@event.presenter.task_form_remarks(task: @task))
				@submit      = create_submit(retlnk: edit_event_path)
			end
	end
end
