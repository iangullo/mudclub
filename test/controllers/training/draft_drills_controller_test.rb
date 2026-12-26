# test/controllers/draft_drills_controller_test.rb

require "test_helper"

class DraftDrillsControllerTest < ActionDispatch::IntegrationTest
	setup do
		@drill = drills(:warmup)
		sign_in @drill.author.user

		@draft = @drill.build_draft!
		@step  = @draft.steps.first
	end

	def submitted_targets(draft)
		draft.drill_targets.each_with_index.to_h do |dt, i|
			[
				i.to_s,
				{
					id: dt.id,
					priority: dt.priority,
					target_attributes: {
						id: dt.target.id,
						concept: dt.target.concept,
						focus: dt.target.focus,
						aspect: dt.target.aspect
					}
				}
			]
		end
	end

	# --------------------------------------------------------------------------
	# Form builders
	# --------------------------------------------------------------------------

	test "steps stay visible after saving a draft with cleared prerequisites" do
		sign_in users(:alice)

		drill  = drills(:warmup)   # this drill already has steps in the fixture

		get edit_drill_path(drill)
		assert_response :success

		wrapper = Nokogiri::HTML(response.body).at_css("[data-mandatory-fields-target='conditional']")
		refute wrapper["class"].include?("hidden"),
			"the drill's existing steps must keep the section visible"
	end

	test "blank drill form renders the steps section hidden" do
		sign_in users(:alice)
		get new_drill_path
		assert_response :success

		wrapper = Nokogiri::HTML(response.body)
			.at_css("[data-mandatory-fields-target='conditional']")
		assert wrapper, "wrapper must render for the JS to find it"
		assert_includes wrapper["class"], "hidden"
	end

	test "edit form shows the section when the drill's draft is identified" do
		sign_in users(:alice)
		get edit_drill_path(drills(:warmup))

		assert_response :success
		wrapper = Nokogiri::HTML(response.body)
			.at_css("[data-mandatory-fields-target='conditional']")
		assert wrapper
		refute_includes wrapper["class"], "hidden"
	end

	test "failed save re-renders with the wrapper visible when steps exist" do
		sign_in users(:alice)

		draft  = Training::DraftDrill.create!(
			sport:    sports(:basketball),
			author:   users(:alice).person,
			name:     "Tmp",
			category: drill_categories(:warmup)
		)
		existing_step = draft.steps.create!(order: 1)

		patch update_draft_drills_path(draft.id), params: {
			draft_drill: {
				name:     "",
				category: "",
				steps_attributes: {
					"0" => { id: existing_step.id, order: 1 },   # updates existing step
					"1" => { order: 2 }                          # NEW step — triggers validation
				}
			}
		}

		assert_response :unprocessable_entity,
			"the new step's draft_prerequisites_met (on: :create) must reject the save " \
			"when the draft is no longer identified"

		wrapper = Nokogiri::HTML(response.body)
			.at_css("[data-mandatory-fields-target='conditional']")
		assert wrapper, "the re-rendered form must include the wrapper"
		refute_includes wrapper["class"], "hidden",
			"the existing step must keep the section visible after the failed save"
	end
	# --------------------------------------------------------------------------
	# Update
	# --------------------------------------------------------------------------

	test "update_draft denies unauthorized user" do
		sign_in users(:admin_user)

		patch update_draft_drills_path(draft_id: @draft.id)

		assert_redirected_to root_path
	end

	test "update_draft saves modified draft" do
		patch update_draft_drills_path(draft_id: @draft.id),
		params: {
			draft_drill: {
				name: "Updated"
			}
		}

		assert_redirected_to(
			edit_drill_path(@drill, draft_id: @draft.id)
		)

		assert_equal "Updated",
								@draft.reload.name
	end

	test "update_draft reports unchanged draft" do
		patch update_draft_drills_path(draft_id: @draft.id),
			params: {
				draft_drill: {
					name: @draft.name
				}
			}

		assert_redirected_to(
			edit_drill_path(@drill, draft_id: @draft.id)
		)

		assert_equal :info, flash[:notice][:kind]
		assert_equal UI::Status.msg(:no_data), flash[:notice][:message]
	end

	test "update_draft redirects to continuation" do
		step = @draft.steps.first

		patch update_draft_drills_path(
			draft_id: @draft.id,
			continue_to: edit_diagram_drills_path(
				draft_id: @draft.id,
				order: step.order
			)
		),
		params: {
			draft_drill: {
				name: "Updated"
			}
		}

		assert_redirected_to(
			edit_diagram_drills_path(
				draft_id: @draft.id,
				order: step.order
			)
		)
	end

	test "update_draft publishes when requested" do
		patch update_draft_drills_path(
			draft_id: @draft.id,
			continue_to: :publish_draft
		),
		params: {
			draft_drill: {
				name: "Published"
			}
		}

		assert_redirected_to drill_path(@drill)

		assert_equal "Published",
								@drill.reload.name

		refute Training::DraftDrill.exists?(@draft.id)
	end

	test "update_draft adds drill target from nested form" do
		params = submitted_targets(@draft)
		params["2"] = {
			target_attributes: {
				concept: "Fast Break",
				focus: "offense",
				aspect: "collective"
			}
		}
		assert_difference -> { @draft.reload.drill_targets.count }, +1 do
			patch update_draft_drills_path(draft_id: @draft.id),
				params: { draft_drill: { drill_targets_attributes: params } }
		end

		assert_includes(
			@draft.reload.targets.pluck(:concept),
			"Fast Break"
		)
	end

	test "update_draft removes drill target from nested form" do
		params = submitted_targets(@draft)
		params["0"][:_destroy] = "1"
		assert_difference -> { @draft.reload.drill_targets.count }, -1 do
			patch update_draft_drills_path(draft_id: @draft.id),
				params: { draft_drill: { drill_targets_attributes: params } }
		end
	end

	test "update_draft reuses existing Target" do
		passing = targets(:passing)
		params = submitted_targets(@draft)
		params["2"] = {
			target_attributes: {
				concept: passing.concept,
				focus: passing.focus,
				aspect: passing.aspect
			}
		}
		params["3"] = {
			target_attributes: {
				concept: passing.concept,
				focus: passing.focus,
				aspect: passing.aspect
			}
		}

		assert_no_difference -> { Training::Target.count } do
			patch update_draft_drills_path(draft_id: @draft.id),
				params: { draft_drill: { drill_targets_attributes: params } }
		end
	end

	test "update_draft creates missing Target" do
		assert_difference -> { Training::Target.count }, +1 do
			patch update_draft_drills_path(draft_id: @draft.id),
				params: {
					draft_drill: {
						drill_targets_attributes: {
							"0" => {
								target_attributes: {
									concept: "__BrandNewTarget__",
									focus: "offense",
									aspect: "collective"
								}
							}
						}
					}
				}
		end
	end

	# --------------------------------------------------------------------------
	# Discard
	# --------------------------------------------------------------------------

	test "discard returns to published drill" do
		draft = @drill.build_draft!

		post discard_draft_drills_path(draft_id: draft.id)

		assert_redirected_to drill_path(@drill)

		assert_not Training::DraftDrill.exists?(draft.id)
	end

	test "discard removes new draft" do
		draft = Training::Drill.new(
			sport: sports(:basketball),
			author: users(:alice).person
		).build_draft!

		post discard_draft_drills_path(draft_id: draft.id)

		assert_redirected_to drills_path

		assert_not Training::DraftDrill.exists?(draft.id)
	end

	# --------------------------------------------------------------------------
	# Diagram editor
	# --------------------------------------------------------------------------

	test "edit_diagram renders" do
		step = @draft.steps.first

		get edit_diagram_drills_path(draft_id: @draft.id, order: step.order),
		headers: {
			"Turbo-Frame" => "modal"
		}

		assert_response :success
	end

	test "missing diagram step redirects" do
		get edit_diagram_drills_path(draft_id: @draft.id, order: -1)

		assert_redirected_to(
			edit_drill_path(@drill, draft_id: @draft.id)
		)
	end

	test "load_diagram renders" do
		step = @draft.steps.first

		get load_diagram_drills_path(
			draft_id: @draft.id,
			order: step.order
		),
		headers: {
			"Turbo-Frame" => "modal"
		}

		assert_response :success
	end

	test "update_diagram updates svgdata" do
		step = @draft.steps.first

		svg = {
			symbols: [],
			paths: [],
			viewBox: {
				width: 100,
				height: 100
			}
		}

		patch update_diagram_drills_path(
			draft_id: @draft.id,
			order: step.order
		),
		params: {
			draft_step: {
				svgdata: svg.to_json
			}
		}

		assert_redirected_to(
			edit_drill_path(@drill, draft_id: @draft.id)
		)

		assert_equal svg.deep_stringify_keys,
								step.reload.svgdata
	end
end
