class CreateDraftDrillsAndRelatedTables < ActiveRecord::Migration[8.0]
	def change
		create_table :draft_drills do |t|
			t.references :published, null: true, foreign_key: { to_table: :drills, on_delete: :nullify }
			t.references :sport, null: false, foreign_key: true
			t.references :category, null: true, foreign_key: { to_table: :drill_categories, on_delete: :nullify }
			t.references :author, null: true, foreign_key: { to_table: :people, on_delete: :nullify }

			t.string :name, null: false
			t.text :description
			t.text :material
			t.integer :court_mode, null: false, default: 0

			t.timestamps
		end

		create_table :draft_steps do |t|
			t.references :draft_drill, null: false, foreign_key: true
			t.references :published, null: true, foreign_key: { to_table: :steps, on_delete: :nullify }

			t.integer :order, null: false
			t.jsonb :svgdata, null: true

			t.timestamps
		end

		add_index :draft_steps, [ :draft_drill_id, :order ], unique: true

		create_table :draft_drill_targets do |t|
			t.references :draft_drill, null: false, foreign_key: true
			t.references :published, null: true, foreign_key: { to_table: :drill_targets, on_delete: :nullify }
			t.references :target, null: false, foreign_key: true

			t.integer :priority, null: false, default: 0

			t.timestamps
		end

		create_join_table :draft_drills, :skills, table_name: :draft_drills_skills do |t|
			t.index [ :draft_drill_id, :skill_id ], unique: true
		end
	end
end
