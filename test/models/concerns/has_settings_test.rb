# test/models/has_settings_test.rb
require "test_helper"

class HasSettingsTest < ActiveSupport::TestCase
	# The concern's reader/writer call `super`, so we need a backing
	# superclass with real `settings`/`settings=` methods — exactly how
	# ActiveRecord's attribute methods sit beneath the concern in production.
	class SettingsBacking
		attr_accessor :settings
	end

	class Record < SettingsBacking
		include HasSettings

		# Mirror ActiveRecord's `update!` for the only column the concern touches.
		def update!(attrs)
			self.settings = attrs[:settings]
			true
		end
	end

	def build
		Record.new
	end

	# ------------------------------------------------------------------
	# #settings
	# ------------------------------------------------------------------
	test "#settings returns {} when the column is nil" do
		assert_equal({}, build.settings)
	end

	test "#settings deep-symbolizes keys" do
		r = build
		r.settings = {
			"outer" => { "inner" => 1, "list" => [ { "deep" => true } ] }
		}
		assert_equal({ outer: { inner: 1, list: [ { deep: true } ] } }, r.settings)
	end

	test "#settings is idempotent for already-symbolized input" do
		r = build
		r.settings = { a: { b: 1 } }
		assert_equal({ a: { b: 1 } }, r.settings)
	end

	test "#settings returns a fresh hash each read" do
		r = build
		r.settings = { a: 1 }
		refute_same r.settings, r.settings
	end

	# ------------------------------------------------------------------
	# #settings=
	# ------------------------------------------------------------------
	test "#settings= stores nil as nil (no implicit default)" do
		r = build
		r.settings = { a: 1 }
		r.settings = nil

		# The setter passes nil through to the backing accessor verbatim.
		# (The reader normalizes nil back to {} — see the test below.)
		assert_nil SettingsBacking.instance_method(:settings).bind_call(r)

		# ...and the reader still presents a hash to callers.
		assert_equal({}, r.settings)
	end

	test "#settings= accepts objects responding to #to_h" do
		fake = Object.new
		def fake.to_h; { "a" => 1 }; end

		r = build
		r.settings = fake
		assert_equal({ a: 1 }, r.settings)
	end

	test "#settings= accepts a symbol-keyed hash unchanged" do
		r = build
		r.settings = { theme: "dark" }
		assert_equal({ theme: "dark" }, r.settings)
	end

	# ------------------------------------------------------------------
	# #update_settings!
	# ------------------------------------------------------------------
	test "#update_settings! merges, persists and returns self" do
		r = build
		r.settings = { theme: "dark", "locale" => "en" }

		result = r.update_settings!(theme: "light", notifications: true)

		assert_same r, result
		assert_equal(
			{ theme: "light", locale: "en", notifications: true },
			r.settings
		)
	end

	test "#update_settings! deep-symbolizes incoming attrs" do
		r = build
		r.settings = {}
		r.update_settings!("profile" => { "name" => "x" })
		assert_equal({ profile: { name: "x" } }, r.settings)
	end

	test "#update_settings! is a no-op when attrs are empty" do
		r = build
		r.settings = { a: 1 }
		r.update_settings!({})
		assert_equal({ a: 1 }, r.settings)
	end

	test "#update_settings! is chainable" do
		r = build
		r.update_settings!(a: 1).update_settings!(b: 2)
		assert_equal({ a: 1, b: 2 }, r.settings)
	end
end
