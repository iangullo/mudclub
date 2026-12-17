# test/i18n/locale_variants.rb
require "test_helper"

class LocaleVariantsTest < ActiveSupport::TestCase
	test "variant tokens still resolve as variants" do
		I18n.with_locale(:en) do
			assert_equal "Match", Competition::Match.label(:short)
			assert_equal "Matches", Competition::Match.label(:plural)
		end
	end

	test "field keys resolve through fld after TEXT_VARIANTS trim" do
		I18n.with_locale(:en) do
			assert_equal "Home",   Competition::Match.fld(:home)
			assert_equal "L",      Competition::Match.fld(:lost)
			assert_equal "W",      Competition::Match.fld(:won)
			assert_equal "Opponent", Competition::Match.fld(:rival)
		end
	end
end
