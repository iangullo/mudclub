class CreateConcernTestTables < ActiveRecord::Migration[8.0]
	def change
	  create_table(:sync_test_sources, if_not_exists: true) do |t|
		  t.string :name
		  t.text   :notes
		  t.timestamps
	  end

		create_table(:draft_sync_test_sources, if_not_exists: true) do |t|
			t.string :name
			t.text   :notes
			t.bigint :published_id
			t.timestamps
		end

		create_table(:pub_test_sources, if_not_exists: true) do |t|
			t.string :name
			t.text   :notes
			t.timestamps
		end

		create_table(:draft_pub_test_sources, if_not_exists: true) do |t|
			t.string :name
			t.text   :notes
			t.bigint :published_id
			t.timestamps
		end
	end
end
