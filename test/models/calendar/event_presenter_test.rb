require "test_helper"

class EventPresenterTest < ActiveSupport::TestCase
	FakeEvent = Struct.new(:kind)

	test ".specific returns the subclass matching the canonical kind" do
		{
			holiday:     Calendar::EventPresenter::Holiday,
			training:    Calendar::EventPresenter::Training,
			match:       Calendar::EventPresenter::Match,
			competition: Calendar::EventPresenter::Competition,
			meeting:     Calendar::EventPresenter::Base,
			social:      Calendar::EventPresenter::Base,
			other:       Calendar::EventPresenter::Base
		}.each do |kind, expected|
			assert_instance_of expected, Calendar::EventPresenter.specific(event: FakeEvent.new(kind)),
				"expected #{expected} for #{kind}"
		end
	end

	test ".specific raises on blank kind" do
		error = assert_raises(ArgumentError) do
			Calendar::EventPresenter.specific(event: FakeEvent.new(nil))
		end
		assert_match(/cannot be blank/, error.message)
	end

	test ".specific falls back to Base for kinds with no subclass" do
		assert_instance_of Calendar::EventPresenter::Base,
			Calendar::EventPresenter.specific(event: FakeEvent.new(:nonexistent))
	end
end
