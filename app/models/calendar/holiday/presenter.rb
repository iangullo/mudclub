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

# app/models/calendar/holiday/presenter.rb
# ================================================
# Holiday Event presenter hooks - simplest of all
# ================================================
class Calendar::Holiday::Presenter < ::Calendar::Event::Presenter
	def has_time?  = false
	def title_rows = 3

	def header_fragments(res:, policy: nil, user: nil, form: nil, cols: nil, **)
		if form
			res << [ UI::Item.field(kind: :text_box, key: :name, value: event.name, cols:) ]
		else
			res << [ UI::Item.label(event.name, cols:) ]
		end
		res << UI::Item.gap_row(cols: cols || 1)
		res
	end
end
