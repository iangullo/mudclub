class ImprovedDrillDraftTables < ActiveRecord::Migration[8.0]
	def up
		enable_extension "pgcrypto" unless extension_enabled?("pgcrypto")

		# ----------------------------------------------------------------------
		# Remove dependent tables first
		# ----------------------------------------------------------------------

		drop_table :draft_drills_skills, if_exists: true
		drop_table :draft_drill_targets, if_exists: true
		drop_table :draft_steps, if_exists: true
		drop_table :draft_drills, if_exists: true

		# ----------------------------------------------------------------------
		# Draft drills
		# ----------------------------------------------------------------------

		create_table :draft_drills, id: :uuid do |t|
			t.references :published,
									type: :bigint,
									null: true,
									foreign_key: {
										to_table: :drills,
										on_delete: :nullify
									}

			t.references :sport,
									null: true,
									foreign_key: true

			t.references :category,
									null: true,
									foreign_key: {
										to_table: :drill_categories,
										on_delete: :nullify
									}

			t.references :author,
									null: true,
									foreign_key: {
										to_table: :people,
										on_delete: :nullify
									}

			t.string  :name
			t.text    :description
			t.text    :material
			t.integer :court_mode,
								null: false,
								default: 0

			t.timestamps
		end

		# ----------------------------------------------------------------------
		# Draft steps
		# ----------------------------------------------------------------------

		create_table :draft_steps, id: :uuid do |t|
			t.references :draft_drill,
									type: :uuid,
									null: false,
									foreign_key: {
										on_delete: :cascade
									}

			t.references :published,
									type: :bigint,
									null: true,
									foreign_key: {
										to_table: :steps,
										on_delete: :nullify
									}

			t.integer :order
			t.jsonb :svgdata

			t.timestamps
		end

		add_index :draft_steps,
							[ :draft_drill_id, :order ],
							unique: true

		# ----------------------------------------------------------------------
		# Draft targets
		# ----------------------------------------------------------------------

		create_table :draft_drill_targets, id: :uuid do |t|
			t.references :draft_drill,
									type: :uuid,
									null: false,
									foreign_key: {
										on_delete: :cascade
									}

			t.references :published,
									type: :bigint,
									null: true,
									foreign_key: {
										to_table: :drill_targets,
										on_delete: :nullify
									}

			t.references :target,
									null: false,
									foreign_key: true

			t.integer :priority

			t.timestamps
		end

		# ----------------------------------------------------------------------
		# Skills
		# ----------------------------------------------------------------------

		create_table :draft_drills_skills, id: false do |t|
			t.uuid :draft_drill_id, null: false
			t.bigint :skill_id, null: false

			t.index [ :draft_drill_id, :skill_id ], unique: true

			t.foreign_key :draft_drills,
										column: :draft_drill_id,
										on_delete: :cascade

			t.foreign_key :skills,
										column: :skill_id,
										on_delete: :cascade
		end
	end

	def down
		drop_table :draft_drills_skills, if_exists: true
		drop_table :draft_drill_targets, if_exists: true
		drop_table :draft_steps, if_exists: true
		drop_table :draft_drills, if_exists: true
	end
end
