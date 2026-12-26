# test/test_helper.rb
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "capybara/rails"
require "nokogiri"

Dir[Rails.root.join("test/support/**/*.rb")].sort.each { |f| require f }

class ActiveSupport::TestCase
	include Devise::Test::IntegrationHelpers
	include ApplicationHelper
	include EventHelpers

	setup do
		SymbolRegistry.doc_cache.clear
		SymbolRegistry.symbol_cache.clear
	end

	# Run tests in parallel with specified workers
	parallelize(workers: :number_of_processors)

	# Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
	set_fixture_class(
		# Calendar
		events:        Calendar::Event,

		# Training
		draft_drill_targets: Training::DraftDrillTarget,
		draft_drills:        Training::DraftDrill,
		draft_steps:         Training::DraftStep,
		drill_categories:    Training::DrillCategory,
		drill_targets:       Training::DrillTarget,
		drills:              Training::Drill,
		skills:              Training::Skill,
		steps:               Training::Step,
		session_targets:     Training::SessionTarget,
		targets:             Training::Target,
		tasks:               Training::Task
	)
	fixtures :all

	def attach_test_image(record, attachment_name = :avatar, filename: "avatar.png")
		blob = ActiveStorage::Blob.create_and_upload!(
			io: StringIO.new("\x89PNG\r\n\x1A\nfake-image-data-#{SecureRandom.hex(4)}"),
			filename: filename,
			content_type: "image/png"
		)
		record.public_send(attachment_name).attach(blob)
		blob
	end

	def fake_image_upload(filename: "uploaded_face.png", content_type: "image/png")
		valid_1x1_png = Base64.decode64(
			"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="
		)
		Rack::Test::UploadedFile.new(
			StringIO.new(valid_1x1_png + SecureRandom.random_bytes(4)),
			content_type,
			true,
			original_filename: filename
		)
	end

	def parsed(html)
		Nokogiri::HTML.fragment(html)
	end

	# minitest/mock style Stub to avoid adding dependency of minitest/mock.
	# Use:  with_stub(Rails.application.config, :cache_store, :solid_cache_store) { ... }
	def with_stub(receiver, method_name, value)
		had_singleton = receiver.singleton_methods(false).include?(method_name)
		original = receiver.method(method_name) if had_singleton
		receiver.define_singleton_method(method_name) { |*_args, **_kwargs, &_blk| value }
		yield
	ensure
		if had_singleton
			receiver.define_singleton_method(method_name, original)
		else
			receiver.singleton_class.send(:remove_method, method_name) if receiver.singleton_methods(false).include?(method_name)
		end
	end
end

class FakeEvent
	attr_reader :kind, :name, :date_string

	def initialize(kind:, name: "Test", date_string: "15/01/2026", label: nil)
		@kind        = kind
		@name        = name
		@date_string = date_string
		@label       = label
	end

	def kind_label
		@label || Calendar::Catalog::EventKinds.fetch(@kind).label
	end

	def to_s(style: nil)
		base  = @label
		base += ": #{@name}" if holiday_name_applies?
		style == "notice" ? "#{base} (#{@date_string})" : base
	end

	private
		def holiday_name_applies?
			@kind.to_s.in?(%w[holiday rest]) && @name.present? && @name != kind_label
		end
end

Minitest.after_run do
	if ActiveStorage::Blob.service.respond_to?(:root)
		FileUtils.rm_rf(ActiveStorage::Blob.service.root)
	end
end
