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

# app/models/training/session.rb
# ================================================
# Event specialization for Training sessions
# ================================================
class Training::Session < Calendar::Event
	localized_as "training.session"
	def presenter = @presenter ||= Presenter.new(self)

	# return name of assocatied symbol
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

	#-------------------------------------
	# Session-specific helpers
	#-------------------------------------

	# return list of defensive targets
	def def_targets
		res = Array.new
		self.event_targets.each { |tev|
			res << tev if tev.target.defense?
		}
		res
	end

	# return list of offensive targets
	def off_targets
		res = Array.new
		self.event_targets.each { |tev|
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

	private
		# Training::Session scheduling
		def apply_schedule(date)
			return unless team

			slot = team.next_slot(team.events.sessions.chronological.last)
			if slot
				training_date = slot.next_date || date
				self.start_time  = (training_date + slot.hour.hours + slot.min.minutes).to_datetime
				self.duration    = slot.duration
				self.location_id = slot.location_id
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

			@modified ||= Calendar::EventTarget.synchronize_from_params(
				collection: event_targets,
				params:
			) do |event_target|
				event_target.priority =
					if event_target.target&.offense?
						priorities[:off].tap { priorities[:off] += 1 }
					elsif event_target.target&.defense?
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

		# specific hooks for Training:Session rebuilding
		def rebuild_extras(f_data, _s_data)
			check_targets(f_data[:event_targets_attributes]) if f_data[:event_targets_attributes]
			check_tasks(f_data[:tasks_attributes]) if f_data[:tasks_attributes]
		end
end
