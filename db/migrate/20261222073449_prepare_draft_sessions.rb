class PrepareDraftSessions < ActiveRecord::Migration[8.0]
	def change
		enable_extension "pgcrypto" unless extension_enabled?("pgcrypto")

		add_column :locations, :uuid, :uuid,
								default: -> { "gen_random_uuid()" }, null: false

		add_index :locations, :uuid, unique: true

		create_table :draft_sessions, id: :uuid do |t|
			t.uuid     :published_uuid
			t.uuid     :club_uuid,     null: false
			t.uuid     :team_uuid,     null: false
			t.uuid     :location_uuid, null: false
			t.integer  :kind
			t.string   :name
			t.datetime :start_time
			t.datetime :end_time
			t.boolean  :home, default: true

			t.timestamps
		end

		add_foreign_key :draft_sessions, :events,
										column: :published_uuid, primary_key: :uuid
		add_foreign_key :draft_sessions, :clubs,
										column: :club_uuid, primary_key: :uuid
		add_foreign_key :draft_sessions, :teams,
										column: :team_uuid, primary_key: :uuid
		add_foreign_key :draft_sessions, :locations,
										column: :location_uuid, primary_key: :uuid

		add_index :draft_sessions, :published_uuid, unique: true
		add_index :draft_sessions, :club_uuid
		add_index :draft_sessions, :team_uuid
		add_index :draft_sessions, :location_uuid

		create_table :draft_tasks, id: :uuid do |t|
			t.references :draft_session, type: :uuid, null: false, foreign_key: true
			t.uuid       :published_uuid
			t.uuid       :drill_uuid, null: false
			t.integer    :order
			t.integer    :duration

			t.timestamps
		end

		add_foreign_key :draft_tasks, :tasks,
										column: :published_uuid, primary_key: :uuid
		add_foreign_key :draft_tasks, :drills,
										column: :drill_uuid, primary_key: :uuid

		add_index :draft_tasks, :published_uuid, unique: true
		add_index :draft_tasks, :drill_uuid
		add_index :draft_tasks, [ :draft_session_id, :order ], unique: true

		create_table :draft_session_targets, id: :uuid do |t|
			t.references :draft_session, type: :uuid, null: false, foreign_key: true
			t.uuid       :published_uuid
			t.uuid       :target_uuid, null: false
			t.integer    :priority

			t.timestamps
		end

		add_foreign_key :draft_session_targets, :event_targets,
										column: :published_uuid, primary_key: :uuid
		add_foreign_key :draft_session_targets, :targets,
										column: :target_uuid, primary_key: :uuid

		add_index :draft_session_targets, :published_uuid, unique: true
		add_index :draft_session_targets, [ :draft_session_id, :priority ], unique: true
		add_index :draft_session_targets, [ :draft_session_id, :target_uuid ], unique: true
	end
end
