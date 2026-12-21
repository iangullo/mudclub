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

module Filterable
	def filter!(resource)
		store_filters(resource)
		apply_filters(resource)
	end

	private

		def apply_filters(resource)
			filters = (session[filter_session_key(resource)] || {}).with_indifferent_access
			resource.filter(filters)
		end

		def filter_params_for(resource)
			allowed_keys = resource::FILTER_PARAMS.flat_map { |k| k.is_a?(Hash) ? k.keys : k }
			params.slice(*allowed_keys).permit(resource::FILTER_PARAMS).to_h
		end

		def filter_session_key(resource)
			"#{resource.to_s.underscore}_filters"
		end

		def store_filters(resource)
			key = filter_session_key(resource)
			session[key] ||= {}
			session[key].merge!(filter_params_for(resource))
		end
end
