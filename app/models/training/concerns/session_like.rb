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

# app/models/training/concerns/session_like.rb
# ================================================
# Shared behaviour for Session draft/canonical models
# ================================================
module Training
	module Concerns
		module SessionLike
			extend ActiveSupport::Concern

			EVENT_KIND = :session

			# -------------------------------------------------------------------------
			# Ensure loading of...
			# -------------------------------------------------------------------------
			included do
				unless reflect_on_association(:session_targets)
					raise "#{name} must declare has_many :session_targets before including SessionLike"
				end

				unless reflect_on_association(:tasks)
					raise "#{name} must declare has_many :tasks before including SessionLike"
				end

				localized_as "training.session"
				has_many :targets, class_name: "Training::Target", through: :session_targets

				accepts_nested_attributes_for :targets, reject_if: :all_blank, allow_destroy: true

				after_initialize  :ensure_kind
				before_validation :ensure_kind
			end

			# -------------------------------------------------------------------------
			# Public API
			# -------------------------------------------------------------------------

			# return name of associated symbol
			def symbol
				concept   = "session"
				namespace = self&.team&.sport&.name || "sport"
				{ concept:, options: { namespace: } }
			end

			# return session title
			def title(show: nil, copy: nil, print: nil)
				show ?
					team.to_s :
					"#{title_action_prefix(show:, copy:)}#{kind_label}"
			end

			# return list of defensive targets
			def def_targets
				res = Array.new
				self.session_targets.each { |tev|
					res << tev if tev.target.defense?
				}
				res
			end

			# return list of offensive targets
			def off_targets
				res = Array.new
				self.session_targets.each { |tev|
					res << tev if tev.target.offense?
				}
				res
			end

			# return strings fro associated targets
			def print_targets(kind: nil)
				cad = ""
				self.targets.each do |target|
					cad += "\n\t" unless cad == ""
					cad += target.concept
				end
				cad
			end

			# return a collection of Drills associated with this event
			def drill_list
				res = Array.new
				self.tasks.each { |tsk| res.push(tsk.drill) }
				res.uniq
			end

			def work_duration
				res = 0
				self.tasks.each { |tsk| res = res + tsk.duration }
				res.to_s + "\'"
			end

			#-------------------------------------
			# Internal support methods
			#-------------------------------------
			private
				# Session scheduling
				def apply_schedule(date)
					return unless team

					proposal = Calendar::Schedule.new(team:).propose(date)

					if proposal
						proposal.apply_to(self)
					else
						self.start_time  = (date + 16.hours).to_datetime
						self.duration    = 60
						self.location_id = 0
					end
				end

				# checks targets_attributes parameter received and manage adding/removing
				# from the target collection - remove duplicates from list
				def check_targets(params)
					priorities = { off: 1, def: 1 }

					@modified ||= target_model.synchronize_from_params(
						collection: session_targets,
						params:
					) do |session_target|
						session_target.priority =
							if session_target&.offense?
								priorities[:off].tap { priorities[:off] += 1 }
							elsif session_target&.defense?
								priorities[:def].tap { priorities[:def] += 1 }
							else
								1
							end
					end
				end

				# checks tasks_attributes parameter received and manage adding/removing
				# from the task collection - ALLOWING DUPLICATES.
				def check_tasks(t_array)
					order = 1
					t_array.each { |t| # manage associations
						tsk = self.tasks.find_by_id(t[1][:id].to_i)
						if t[1][:_destroy] == "1" # delete task
							tsk.delete
						else
							tsk.rebuild(t[1])
							tsk.order = order
							@event_changed = tsk.save if tsk.changed?
							order += 1
						end
					}
				end

				def ensure_kind
				  self.kind = self.class::EVENT_KIND
				end

				# specific hooks for Training:Session rebuilding
				def rebuild_extras(f_data, _s_data)
					check_targets(f_data[:session_targets_attributes]) unless f_data[:session_targets_attributes].blank?
					check_tasks(f_data[:tasks_attributes]) unless f_data[:tasks_attributes].blank?
				end

				def target_model = session_targets.klass
				def task_model   = tasks.klass
		end
	end
end
