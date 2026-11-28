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
module Filterable
	def filter!(resource)
		store_filters(resource)
		apply_filters(resource)
	end

	private

	def store_filters(resource)
		session["#{resource.to_s.underscore}_filters"] = {} unless session.key?("#{resource.to_s.underscore}_filters")

		session["#{resource.to_s.underscore}_filters"].merge!(filter_params_for(resource))
	end

	def filter_params_for(resource)
		params.permit(resource::FILTER_PARAMS)
	end

	def apply_filters(resource)
		resource.filter(session["#{resource.to_s.underscore}_filters"])
	end
end
