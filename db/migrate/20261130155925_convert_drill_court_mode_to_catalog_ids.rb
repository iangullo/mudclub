class ConvertDrillCourtModeToCatalogIds < ActiveRecord::Migration[8.0]
	class Drill < ApplicationRecord
		self.table_name = "drills"
	end

	class Sport < ApplicationRecord
		self.table_name = "sports"
	end

	def up
		add_column :drills, :court_mode_new, :integer

		Drill.reset_column_information

		Drill.find_each do |drill|
			sport = Sport.find(drill.sport_id).specific

			entry = sport.court_modes[drill[:court_mode]&.to_sym]

			raise <<~MSG unless entry
        Unknown court_mode '#{drill[:court_mode]}' for Drill ##{drill.id}
			MSG

			drill.update_columns(court_mode_new: entry.id)
		end

		remove_column :drills, :court_mode
		rename_column :drills, :court_mode_new, :court_mode

		change_column_default :drills, :court_mode, 0
		change_column_null :drills, :court_mode, false
	end

	def down
		add_column :drills, :court_mode_key, :string

		Drill.reset_column_information

		Drill.find_each do |drill|
			sport = Sport.find(drill.sport_id).specific

			entry = sport.court_modes.fetch(drill[:court_mode])

			raise <<~MSG unless entry
        Unknown court_mode id #{drill[:court_mode]} for Drill ##{drill.id}
			MSG

			drill.update_columns(court_mode_key: entry.key.to_s)
		end

		remove_column :drills, :court_mode
		rename_column :drills, :court_mode_key, :court_mode

		change_column_default :drills, :court_mode, "full"
	end
end
