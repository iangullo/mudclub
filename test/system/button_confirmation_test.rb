# test/system/button_confirmation_test.rb

require "application_system_test_case"

class ButtonConfirmationTest < ApplicationSystemTestCase
	%w[
		save-btn
		import-btn
		delete-btn
		anonymize-btn
		clear-btn
	].each do |btn_class|
		test "clicking .#{btn_class} triggers window.confirm only once" do
			visit "/_test_button_confirmation"
save_and_open_page
			page.execute_script(<<~JS)
        window.__confirmCount = 0;

        window.confirm = function() {
          window.__confirmCount++;
          return false;
        };
			JS

			find(".#{btn_class}").click

			Timeout.timeout(Capybara.default_max_wait_time) do
				sleep 0.05 until page.evaluate_script("window.__confirmCount") >= 1
			end

			sleep 0.1

			assert_equal(
				1,
				page.evaluate_script("window.__confirmCount"),
				"Expected exactly one confirmation for .#{btn_class}"
			)
		end
	end
end
