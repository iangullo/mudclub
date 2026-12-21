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

# app/helpers/home_helper.rb
# ================================================
# View helpers for home pages
# ================================================
module HomeHelper
	#---------------------------------------------------------
	# fields for anonymous views
	#---------------------------------------------------------
	def home_anonymous_fields
		[ [ item.label(Clubs.label(:plural)) ] ]
	end

	# user login fields
	def home_closed
		size = "30x30"
		[
			item.gap_row,
			item.gap_row,
			[ { kind: :title, value: I18n.t("core.application.label"), cols: 2, align: :center } ],
			[ { kind: :subtitle, value: Server.msg(:purpose_1), cols: 2, align: :center } ],
			item.gap_row,
			[ item.symbol(:drill, { namespace: :sport }, size:), item.string(Server.msg(:purpose_2)) ],
			[ item.symbol(:team, size:), item.string(Server.msg(:purpose_3)) ],
			[ item.symbol(:plan, size:), item.string(Server.msg(:purpose_4)) ],
			item.gap_row,
			item.gap_row,
			item.gap_row,
			[ home_login_button ],
			item.gap_row,
			item.gap_row
		]
	end

	def home_login_button
		item.button(
			{
				kind: :jump, url: "/users/sign_in", data: { turbo_frame: "_top" },
				symbol: UI.symbol_hash(:login, type: :button, size: "30x30"),
				label: User.act(:sign_in),
				d_class: "rounded bg-blue-900 text-white font-semibold hover:bg-blue-700 p-1 text-center" },
				cols: 2
			)
	end
end
