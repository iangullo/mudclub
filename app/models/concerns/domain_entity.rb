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
# frozen_string_literal: true

# app/models/concerns/domain_entity.rb
# ================================================
# Future use for audit trails
# ================================================
module DomainEntity
	extend ActiveSupport::Concern

	class_methods do
		def find_public!(identifier)
			find_by!(public_key => identifier)
		end

		def foreign_key_for(name)
			"#{name.to_s.demodulize.underscore}_uuid"
		end

		def identity_attributes
			%w[id uuid legacy_id]
		end

		def public_key
			columns_hash["uuid"] ? :uuid : primary_key.to_sym
		end
	end

	def initialize_dup(other)
		super
		self.uuid = nil
	end

	def legacy_id
		return self[:legacy_id] if has_attribute?(:legacy_id)
		return self[:id] if has_attribute?(:uuid)

		nil
	end

	def public_id
		self[self.class.public_key]
	end
end
