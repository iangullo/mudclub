class AddUuidToDomainObjects < ActiveRecord::Migration[8.0]
	TABLES = %i[
		attendances clubs documents drills drill_targets
		events event_targets people person_relationships
		registration_messages slots stats steps targets tasks
		teams team_targets users user_actions versions
	].freeze

	def change
		enable_extension "pgcrypto" unless extension_enabled?("pgcrypto")

		TABLES.each { |table| add_uuid_to table }
	end

	private
		def add_uuid_to(table)
			return if column_exists?(table, :uuid)

			add_column table, :uuid, :uuid,
												default: -> { "gen_random_uuid()" }, null: false

			add_index table, :uuid, unique: true unless index_exists?(table, :uuid)
		end
end
