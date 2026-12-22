# MudClub - The open source Rails platform to manage amateur sports clubs.
# Copyright (C) 2026  Iván González Angullo
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as published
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

# app/helpers/people_helper.rb
# ================================================
# View helpers to handle people
# ================================================
module PeopleHelper
	# Multipurpose person title definition
	def person_header(icon: UI.symbol_hash(:person), title:, subtitle: nil, rows: 3, cols: nil, size: "75x100", css: "max-w-75 max-h-100 rounded align-top m-1", form: nil)
		UI.header_start(icon:, title:, subtitle:, rows:, cols:, size:, css:, form:)
	end

	#----------------------------------------------
	# Field definitions for person show
	#----------------------------------------------
	def person_show_header(pobj, title: nil, rows: 3, cols: nil, id_pic: true)
		owned  = !pobj.is_a?(Person)
		person = owned ? pobj.person : pobj

		icon     = pobj.picture
		title  ||= pobj.label(gender: pobj.female ? :female : nil)
		subtitle = person&.nick&.presence || person&.name

		fields   = person_header(icon:, title:, subtitle:, rows:, cols:)
		c_field  = person_contact_item(person)
		id_field = id_pic ?
			person_idpic(person) :
			{ kind: :string, value: pobj&.person&.dni || Person.msg(:no_id) }

		fields += [
			[ item.label(person&.surname, cols:) ],
			[
				c_field,
				{ kind: :string, value: date_string(person&.birthday), class: "items-center", cols: }
			],
			[ item.gap, id_field ]
		]
		if owned
			fields.last[0] = participation_club_field(pobj)
		end
		fields
	end

	# FieldComponent fields to show a person
	def person_show_fields(person, title: Person.label, icon: person&.picture)
		[
			[
			item.symbol(:home, { size: "25x25", title: Person.fld(:address) }, class: "align-top", align: :right),
			{ kind: :string, value: simple_format("#{@person&.address}"), align: :left }
			]
		]
	end

	def person_show_guardians(obj)
		guardians = obj&.guardians
		return nil if guardians.blank?

		fields = [
			[
				item.symbol(:person, align: :right),
				item.label(Relationship.kind_label(:guardian, :plural), cols: 2)
			]
		]

		guardians.each do |guardian|
			fields << [
				item.gap,
				{ kind: :text, value: "#{guardian.s_name}" },
				person_contact_item(guardian)
			]
		end
		fields
	end

	def person_summary_fields(person, prepend_gap: false)
		fields = [
			[
				item.symbol(:person, class: "inline-flex"),
				{ kind: :text, value: person.to_s }
			],
			[
				item.gap(0),
				person_contact_item(person)
			]
		]

		return fields unless prepend_gap

		fields.each do |row|
			row.unshift(item.gap)
		end

		fields
	end

	#----------------------------------------------
	# Field definitions for person forms
	#----------------------------------------------
	def person_form_header(pobj, icon: nil, title:, cols: 2, sex: nil, guardians: nil)
		person = pobj.person
		icon ||= person&.picture
		res = person_header(title:, icon:, rows: (sex ? 3 : 4), cols:, form: true)
		res << [ { kind: :text_box, key: :name, value: person&.name, placeholder: Person.fld(:name), cols: 2, mandatory: { length: 2 } } ]
		res << [ { kind: :text_box, key: :surname, value: person&.surname, placeholder: Person.fld(:surname), cols: 2, mandatory: { length: 2 } } ]
		res << (sex ? [ { kind: :label_checkbox, label: Person.t_path(:sex, :female_short), key: :female, value: person&.female, align: :left } ] : [])
		res.last << item.symbol(:calendar)
		res.last << birthday_form_field(person, guardians:)
		res = participation_fields(pobj, res, just_icon: false) unless pobj.is_a?(Person)
		res
	end

	def person_form_fields(person, mandatory_email: nil)
		l_nick  = Person.fld(:nickname)
		l_phone = Person.fld(:phone)
		l_pid   = Person.fld(:national_id, :short)
		l_email = Person.fld(:email)
		l_addr  = Person.fld(:address)
		m_email = { length: 7 } if mandatory_email

		res = [
			[
				item.symbol(:user, { title: l_nick }),
				{ kind: :text_box, key: :nick, size: 8, value: person&.nick, placeholder: l_nick },
				item.gap,
				item.symbol(:call, { title: l_phone }),
				{ kind: :text_box, key: :phone, size: 12, value: person&.phone, placeholder: l_phone }
			],
			[
				item.symbol(:id_front, { title: l_pid }),
				{ kind: :text_box, key: :dni, size: 8, value: person&.dni, placeholder: l_pid },
				item.gap,
				item.symbol(:email, { type: :button, title: l_email }),
				{ kind: :email_box, key: :email, value: person&.email, placeholder: l_email, mandatory: m_email  }
			]
		]
		if person.is_a?(AdmissionPerson) || person&.is_coach? || person&.is_athlete?
			res << [ item.gap(1), person_idpic(person, idpic: :id_front, align: :left, cols: 4) ]
			res << [ item.gap(1), person_idpic(person, idpic: :id_back, align: :left, cols: 4) ]
		end
		res << [
			item.symbol(:home, { size: "25x25", title: l_addr }, class: "align-top"),
			{ kind: :text_area, key: :address, size: 34, cols: 4, lines: 3, value: person&.address, placeholder: l_addr }
		]
	end

	def person_contact_form_fields(person, required: false)
		name    = { label: Person.fld(:name), mandatory: required ? { length: 2 } : nil }
		surname = { label: Person.fld(:surname), mandatory: required ? { length: 2 } : nil  }
		email   = { label: Person.fld(:email), mandatory: required ? { length: 7 } : nil  }
		phone   = { label: Person.fld(:phone), mandatory: required ? { length: 7 } : nil  }

		[
			[
				item.symbol(:person, class: "inline-flex"),
				{ kind: :text_box, key: :name, value: person.name, placeholder: name[:label], mandatory: name[:mandatory], size: 14, cols: 2 },
				item.gap(1),
				{ kind: :text_box, key: :surname, value: person.surname, placeholder: surname[:label], mandatory: surname[:mandatory], size: 19, cols: 2 }
			],
			[
				item.gap(0),
				item.symbol(:call, { type: :button, title: phone[:label] }, class: "inline-flex"),
				{ kind: :text_box, key: :phone, value: person.phone, placeholder: phone[:label], mandatory: phone[:mandatory], size: 12 },
				item.gap(1),
				item.symbol(:email, { type: :button, title: email[:label] }, align: :right, class: "inline-flex"),
				{ kind: :email_box, key: :email, value: person.email, placeholder: email[:label], mandatory: email[:mandatory] }
			]
		]
	end

	# nested form to add/edit person relationships
	def person_relationships_form(person)
		res = [ [ item.label(Relationship.label(:plural)) ] ]
		res << [
			{
				kind: :nested_form,
				model: "person",
				key: :relationships,
				child: -> { Relationship.build_for(person) },
				row: "shared/relationship_fields",
				cols: 2
			}
		]
		res
	end

	# nested form to add/edit person relationships
	def person_merge_fields(pobj, candidates, attrs, current_person: :default)
		current_person = pobj.person if current_person == :default

		pobj_fields = UI.hidden_input_definitions(attrs).to_a

		merge_fields = []
		merge_fields << pobj_fields if pobj_fields.any?
		merge_fields << item.gap_row
		merge_fields << [ item.label(Person.msg(:ambiguous)) ]
		merge_fields << person_merge_radio(candidates, current_person:)
	end

	private
		def birthday_form_field(person, guardians: false)
			bday_fld = { kind: :date_box, key: :birthday, s_year: 1950, e_year: Time.now.year, value: person&.birthday, mandatory: true }

			bday_fld[:i_data] = {
				optional_fields_target: "switch",
				optional_target: "guardians",
				optional_rule: "underage",
				action: "change->optional-fields#toggle"
			} if guardians

			bday_fld
		end

		# button to download an idpic
		def idpic_button(person, idpic)
			{
				kind: :link,
				label: Person.fld(idpic.to_sym, :short),
				url: rails_blob_path(person&.send(idpic), disposition: "attachment"),
				d_class: "inline-flex items-center"
			}
		end

		# wrapper to return correct contact fiedl for a person
		def person_contact_item(person)
			person&.email || person&.phone ?
				{ kind: :contact, email: person.email, phone: person.phone, device:, align: :left } :
				{ kind: :text, value: Person.msg(:no_contact), class: "text-xs" }
		end

		# wrapper to manage return of suitable Field for id Person fields
		# standardised field with icons for player/coach id pics
		def person_idpic(person, idpic: nil, cols: nil, align: :center)
			if idpic	# it is an editor field
				item.upload_button(idpic, Person.fld(idpic, :short), person&.send(idpic)&.filename, symbol: UI.symbol_hash(idpic, size: "20x20", css: "mr-2", title: Person.fld(idpic)), cols:)
			else
				pidpic = person&.idpic_content
				symbol = pidpic[:symbol]
				label  = pidpic[:label]
				if pidpic[:found] && @policy.update?	# dropdown menu
					button = { kind: :link, name: "id-pics", symbol:, label:, append: true, place: "right-start", options: [] }
					button[:options] << idpic_button(person, "id_front") if person&.id_front.attached?
					button[:options] << idpic_button(person, "id_back") if person&.id_back.attached?
					item.dropdown(button, class: "bg-white", cols:)
				else
					{ kind: :icon_label, symbol:, label:, right: true, align: :left, cols: }
				end
			end
		end

		def person_merge_radio(candidates, current_person: nil)
			options = candidates.map do |candidate|
				{ value: candidate.id, label: "#{candidate} (#{candidate.age})" }
			end

			if current_person&.persisted?
				options << { value: "__keep__", label: Person.act(:keep) }
			else
				options << { value: "__new__", label: Person.act(:create) }
			end

			# Default to last option — the operator must actively choose to reuse other.
			[ { kind: :radio_group, key: :person_merge, value: options.last[:value], options: } ]
		end
end
