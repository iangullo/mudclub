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

# app/helpers/registrations_helper.rb
# ================================================
# View helpers to handle registrations
# ================================================
module RegistrationsHelper
	def registration_header(registration = @registration, action: :show)
		icon     = registration.club&.logo
		title    = registration.club&.nick || Server.server_name
		title   += " - #{Registration.label}"
		subtitle = @team ?
			"#{@team} - #{@team.season.name}" :
			registration.kind_label

		header = UI.header_start(icon:, title:, subtitle:)
		header[1].last[:cols] = 3
		header[0] += [
			item.gap,
			participation_status_field(registration)
		]

		header
	end

	# fields to show when looking a registration request
	def registration_show_header(registration = @registration)
		fields = person_show_header(registration, title: Registration.fld(:candidate))
		fields[3][1][:cols] = 2
		fields[4][0] = item.gap
		fields << [ item.label(Relationship.kind_label(:guardian, :plural), cols: 3) ] if registration.candidate.minor?
		fields
	end

	def registration_show_fields(registration = @registration)
		fields = []

		fields << [
			item.button({ kind: :link, symbol: symbol_hash(:document, size: "25x25"), url: rails_blob_path(registration&.send(:payment_terms), disposition: "attachment"), label: Document.kind_label(:payment_terms) }, cols: 3)
		] if registration.payment_terms.attached?

		unless registration.guardian1.blank?
			fields += person_summary_fields(registration.guardian1, prepend_gap: true)
			fields += person_summary_fields(registration.guardian2, prepend_gap: true) if registration.guardian2
		end
		unless registration.requester_kind == "self" || registration.requester.blank? || registration.requester == registration.guardian1
			fields << [ item.label(registration.fld(:requester), cols: 3) ]
			fields += person_summary_fields(registration.requester, prepend_gap: true)
		end
		fields
	end

	#
	def registration_form_header(registration = @registration, action: :edit)
		person_form_header(
			registration,
			icon: registration.candidate.picture,
			title: registration.act(action),
			sex: true,
			guardians: true
		)
	end

	#
	def registration_requester_form_fields(registration = @registration, action: :edit)
		person_contact_form_fields(registration.requester, required: true)
	end

	# for edit/create forms
	def registration_form_fields(registration = @registration, action: :edit)
		fields = []
		club   = @team&.club || @club
		fields << [
			# TODO: SPAN OF FIRST FIELD IS WIDER THAN INTENDED FOR SOME UNKNOWN REASON
			item.symbol(:team, { title: Team.label }, align: :right),
			{ kind: :select_box, key: :requested_team_id, options: club&.open_team_list, value: @team&.id },
			item.hidden_input(:kind, registration.kind || @kind)
		]

		fields.last << item.hidden_input(:token, @token) if @token

		fields += registration_message_fields(action:, cols: 2)

		if doc = registration.club.payment_terms_template
			return fields unless doc.file.attached?

			payment_form = registration.payment_terms.attached? ? registration.payment_terms : nil
			fields += [
				[
					item.button({ kind: :link, symbol: symbol_hash(:document, size: "25x25"), url: rails_blob_path(doc.file, disposition: "attachment"), label: doc.kind_label }, cols: 3)
				],
				[ item.upload_button(:payment_terms, doc.kind_label, payment_form, cols: 3) ]
			]
		end

		fields
	end

	def registration_message_fields(registration = @registration, action:, size: 36, lines: 2, rows: nil, cols: nil)
		res         = []
		placeholder = RegistrationMessage.label
		case action
		when :reject, :request_information, :review
			key       = :message
			value     = nil
			mandatory = { length: 3 }
			res << [ item.label(Registration.act(action)) ]
		when :edit, :create, :new
			key       = :remarks
			value     = registration.remarks
		end
		res << [
			{
				kind: :text_area, key:, value:, size:, lines:,
				mandatory:, placeholder:, rows:, cols:
			}
		]
		res
	end

	# return table for @registrations TableComponent definition
	def registrations_table(registrations = @registrations)
		{
			title: registrations_table_header,
			rows: registrations_table_rows(registrations)
		}
	end

	# return registration TableComponent definition
	def registration_messages_table(messages)
		return if messages.empty?

		title = [
			{ kind: :normal, value: RegistrationMessage.fld(:sent_short) },
			{ kind: :normal, value: RegistrationMessage.fld(:author) },
			{ kind: :normal, value: RegistrationMessage.label }
		]

		rows  = []
		messages.each do |msg|
			items = [
				{ kind: :normal, value: msg.created_at.to_date },
				{ kind: :normal, value: msg.author_label, align: :center },
				{ kind: :normal, value: msg.body }
			]
			rows << { url: "#", items: }
		end
		{ title:, rows: }
	end

	# TODO: will need to add a stimulus controller to handle confirnation for :patch/:get actions
	def registration_button(action, frame: :_top, flip: true, method: :patch)
		act    = action.to_sym
		label  = Registration.act(act == :reject_form ? :reject : act, :short)
		symbol = symbol_hash(:action, variant: act, type: :button)
		data   = method == :patch ? { confirm: Registration.que(act) } : {}

		case action
		when :reject
			type  = :submit
			value = act.to_s
			name  = "commit"
		else
			url = path_for(@registration, action:)
			data[:turbo_method] ||= method
		end

		{ kind: :action, type:, symbol:, name:, title: Registration.act(act),
			label:, value:, url:, frame:, flip:, data: }
	end

	def my_registrations_header
		key = user_signed_in? ? :my_registrations_signed : :my_registrations_anonymous
		UI.header_start(icon: { concept: :registration }, title: Registration.act(key))
	end

	def my_registrations_empty
		[ [ { kind: :text,
					value: Registration.msg(:my_registrations_empty),
					align: :center } ] ]
	end

	def my_registrations_table(registrations, tokens: {})
		{ title: my_registrations_table_header,
			rows:  my_registrations_table_rows(registrations, tokens:) }
	end

	def my_registrations_hint
		Registration.msg(:my_registrations_empty_hint)
	end

	private
		def registrations_table_header
			header = []
			header << { kind: :normal, value: Club.label, align: :center } if @clubs

			header += [
				{ kind: :normal, value: Team.label },
				{ kind: :normal, value: Registration.fld(:kind) },
				{ kind: :normal, value: Person.fld(:name) },
				{ kind: :normal, value: Registration.fld(:status) }
			]

			if @policy.new?
				url = new_path_for(@team || @club, :registration, kind: :athlete)
				header << item.button({ kind: :add, url:, frame: :modal })
			end

			header
		end

		def registrations_table_rows(registrations)
			rows = []

			registrations.each do |reg|
				row = { url: path_for(reg), items: [] }
				if @clubs
					row[:items] << item.icon(reg.club.logo, title: reg.club.nick, align: :center)
				end

				row[:items] << { kind: :normal, value: reg.requested_team ? reg.requested_team.name : "-" }

				row[:items] += [
					{ kind: :normal, value: reg.kind_label },
					{ kind: :normal, value: "#{reg.candidate.name} #{reg.candidate.surname}" },
					item.symbol(
						:status,
						{
							variant: reg.status.to_sym,
							title: "#{reg.status_label}\n#{"(#{date_string(reg.updated_at)}"}"
						},
						class: "border px-1 py-1",
						align: :center
					)
				]
				rows << row
			end

			rows
		end

		def my_registrations_table_header
			[
				{ kind: :normal, value: Club.label(:short),         align: :center },
				{ kind: :normal, value: Team.label },
				{ kind: :normal, value: Registration.fld(:status),  align: :center },
				{ kind: :normal, value: Registration.fld(:created), align: :center }
			]
		end

		def my_registrations_table_rows(registrations, tokens:)
			registrations.map do |reg|
				token     = tokens[reg.id] || tokens[reg.id.to_s]
				available = token.present?

				{
					url:   available ? path_for(reg, token:) : "#",
					items: [
						item.icon(reg.club&.logo, title: reg.club&.nick, align: :center),
						{ kind: :normal, value: reg.requested_team&.name || "—" },
						item.symbol(:status,
												{ variant: reg.status.to_sym, title: reg.status_label },
												align: :center),
						{ kind: :normal, value: date_string(reg.created_at), align: :center }
					]
				}
			end
		end
end
