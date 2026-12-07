class ConvertDrillCourtModeToCatalogIds < ActiveRecord::Migration[8.0]
	class Drill < ApplicationRecord
		self.table_name = "drills"
	end

	COURT_MODE_TO_ID = {
		"full"     => 0,
		"half_off" => 1,
		"half_def" => 2
	}.freeze

	ID_TO_COURT_MODE = COURT_MODE_TO_ID.invert.freeze

	def up
		add_column :drills, :court_mode_new, :integer

		Drill.reset_column_information

		Drill.find_each do |drill|
			id = COURT_MODE_TO_ID.fetch(drill[:court_mode]) do
				raise "Unknown court_mode #{drill[:court_mode].inspect} for Drill ##{drill.id}"
			end

			drill.update_columns(court_mode_new: id)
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
			key = ID_TO_COURT_MODE.fetch(drill[:court_mode]) do
				raise "Unknown court_mode id #{drill[:court_mode]} for Drill ##{drill.id}"
			end

			drill.update_columns(court_mode_key: key)
		end

		remove_column :drills, :court_mode
		rename_column :drills, :court_mode_key, :court_mode

		change_column_default :drills, :court_mode, "full"
	end
end
