class UpdateNamespacedPolymorphicTypes < ActiveRecord::Migration[8.0]
	TYPE_MAP = {
		"Drill"         => "Training::Drill",
		"DrillCategory" => "Training::DrillCategory",
		"DrillTarget"   => "Training::DrillTarget",
		"Skill"         => "Training::Skill",
		"Step"          => "Training::Step",
		"Task"          => "Training::Task",

		"DraftDrill"       => "Training::DraftDrill",
		"DraftDrillTarget" => "Training::DraftDrillTarget",
		"DraftStep"        => "Training::DraftStep",

		"Event"         => "Calendar::Event",
		"EventTarget"   => "Calendar::EventTarget",
		"Slot"          => "Calendar::Slot",
		"Attendance"    => "Calendar::Attendance",
		"Holiday"       => "Calendar::Holiday",
		"Match"         => "Competition::Match",
		"Session"       => "Training::Session"
	}.freeze

	def up
		TYPE_MAP.each do |old_type, new_type|
			migrate_polymorphic(ActiveStorage::Attachment, old_type, new_type)
			migrate_polymorphic(ActionText::RichText, old_type, new_type)
		end
	end

	def down
		TYPE_MAP.each do |old_type, new_type|
			migrate_polymorphic(ActiveStorage::Attachment, new_type, old_type)
			migrate_polymorphic(ActionText::RichText, new_type, old_type)
		end
	end

	private

		def migrate_polymorphic(model, from_type, to_type)
			linked    = 0
			discarded = 0

			model.where(record_type: from_type).find_each do |legacy|
				current = model.find_by(record_type: to_type, record_id: legacy.record_id, name: legacy.name)

				if current
					if model == ActionText::RichText && current.body.blank? && legacy.body.present?
						current.delete
						legacy.update_columns(record_type: to_type)
						linked += 1
					else
						legacy.delete
						discarded += 1
					end
				else
					legacy.update_columns(record_type: to_type)
					linked += 1
				end
			end

			return if linked.zero? && discarded.zero?

			label = model == ActiveStorage::Attachment ? "Attachments" : "RichTexts"
			msg   = "#{label}: #{from_type} -> #{to_type}: #{linked} linked"
			msg  += " (#{discarded} empty/duplicate skipped)" if discarded.positive?
			say(msg, true)
		end
end
