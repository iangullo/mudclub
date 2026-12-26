class RenameTargetsAsTrainingTargets < ActiveRecord::Migration[8.0]
	def change
		rename_table :targets, :training_targets
	end
end
