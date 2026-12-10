# test/controllers/drills_controller_test.rb

require "test_helper"

class DrillsControllerTest < ActionDispatch::IntegrationTest
	setup do
		Server.reload!
		@coach    = Coach.first || Coach.create!(club: clubs(:mudclub), name: "Coach")
		@sport    = Basketball.find_or_create_by!(name: "basketball")
		@category = Training::DrillCategory.create!(name: "Offense", sport: @sport.generic)
		@admin    = users(:admin_user)
		@admin.update!(role: :admin)
		member = Membership.create!(
			person: @admin.person,
			club: teams(:senior_a).club,
			kind: :coach,
			status: :active,
			joined_on: 1.month.ago.to_date
		)
		Assignment.create!(
			membership: member,
			team: teams(:senior_a),
			kind: :head_coach,
			status: :active,
			starts_on: 1.month.ago.to_date
		)
		sign_in @admin
		@drill = drills(:warmup)
	end

	# --------------------------------------------------------------------------
	# Navigation
	# --------------------------------------------------------------------------

	test "index renders" do
		get drills_path

		assert_response :success
	end

	test "show renders" do
		get drill_path(@drill)

		assert_response :success
	end

	test "versions renders" do
		get versions_drill_path(@drill),
				headers: { "Turbo-Frame" => "modal" }

		assert_response :success
	end

	# --------------------------------------------------------------------------
	# New
	# --------------------------------------------------------------------------
	test "new creates draft for new drill" do
		assert_difference("Training::DraftDrill.count", 1) do
			get new_drill_path
		end

		assert_response :success

		draft = Training::DraftDrill.order(:id).last

		assert_nil draft.published
		assert_instance_of Training::DraftDrill, draft
	end

	# --------------------------------------------------------------------------
	# Edit
	# --------------------------------------------------------------------------

	test "edit creates draft from canonical drill" do
		assert_difference("Training::DraftDrill.count", 1) do
			get edit_drill_path(@drill)
		end

		assert_response :success

		draft = Training::DraftDrill.order(:id).last

		assert_equal @drill, draft.published
	end

	test "edit reuses existing draft" do
		draft = @drill.build_draft!

		assert_no_difference("Training::DraftDrill.count") do
			get edit_drill_path(@drill, draft_id: draft.id)
		end

		assert_response :success
		assert_equal @drill, Training::DraftDrill.find(draft.id).published
	end
end
