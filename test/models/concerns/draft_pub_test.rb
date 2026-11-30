require "test_helper"

# =============================================================================
# Test-only models. Defined at top level so that
# `name.delete_prefix("Draft").constantize` resolves correctly.
# =============================================================================
class SyncSource < ApplicationRecord
	self.table_name = "sync_test_sources"
end

class DraftSyncSource < ApplicationRecord
	self.table_name = "draft_sync_test_sources"
	include Synchronizable

	belongs_to :published, class_name: "SyncSource", optional: true

	def draft? = true
	def canonical? = false
end

class PubSource < ApplicationRecord
	self.table_name = "pub_test_sources"
	include Draftable
end

class DraftPubSource < ApplicationRecord
	self.table_name = "draft_pub_test_sources"
	include Publishable
end

# -----------------------------------------------------------------------------
# Create the schema once, at file load time. `if_not_exists: true` makes
# this idempotent and safe across parallel workers (they fork after this
# code runs, so the tables already exist in each forked process's DB
# connection).
# -----------------------------------------------------------------------------
ActiveRecord::Base.connection.tap do |conn|
	conn.create_table(:sync_test_sources, if_not_exists: true) do |t|
		t.string :name
		t.text   :notes
		t.timestamps
	end

	conn.drop_table :draft_sync_test_sources, if_exists: true
	conn.create_table(:draft_sync_test_sources, if_not_exists: true) do |t|
		t.string :name
		t.text   :notes
		t.bigint :published_id
		t.timestamps
	end

	conn.create_table(:pub_test_sources, if_not_exists: true) do |t|
		t.string :name
		t.text   :notes
		t.timestamps
	end

	conn.create_table(:draft_pub_test_sources, if_not_exists: true) do |t|
		t.string :name
		t.text   :notes
		t.bigint :published_id
		t.timestamps
	end
end

# =============================================================================
# Base: opt out of fixture loading only. We keep transactional tests on
# (default) so rows are rolled back between tests.
# =============================================================================
class ConcernsBaseTest < ActiveSupport::TestCase
	self.fixture_table_names = []
end

# =============================================================================
# Synchronizable
# =============================================================================
class SynchronizableConcernTest < ConcernsBaseTest
	test "published_class returns the non-draft class" do
		assert_equal SyncSource, DraftSyncSource.published_class
		assert_equal SyncSource, DraftSyncSource.new.published_class
	end

	test "copy_from! raises when source is not the published class" do
		assert_raises(ArgumentError) do
			DraftSyncSource.new.copy_from!(DraftSyncSource.new)
		end
	end

	test "copy_to! raises when destination is not the published class" do
		assert_raises(ArgumentError) do
			DraftSyncSource.new.copy_to!(DraftSyncSource.new)
		end
	end

	test "copy_from! copies common attributes" do
		source = SyncSource.create!(name: "Alpha", notes: "body")
		draft  = DraftSyncSource.new
		draft.copy_from!(source)
		assert_equal "Alpha", draft.name
		assert_equal "body",  draft.notes
	end

	test "copy_from! links draft to source" do
		source = SyncSource.create!(name: "Alpha", notes: "body")
		draft  = DraftSyncSource.new

		draft.copy_from!(source)

		assert_equal source, draft.published
	end

	test "copy_to! copies common attributes" do
		draft = DraftSyncSource.new(name: "Beta", notes: "payload")
		dest  = SyncSource.new
		draft.copy_to!(dest)
		assert_equal "Beta",    dest.name
		assert_equal "payload", dest.notes
	end

	test "copy_to! updates draft published reference" do
		draft = DraftSyncSource.create!

		published = SyncSource.new
		draft.copy_to!(published)

		assert_equal published, draft.published
		assert_equal published, draft.reload.published
		assert_equal published.id, draft.reload.published_id
	end

	test "copy_from! returns the draft" do
		source = SyncSource.create!(name: "Alpha")
		draft  = DraftSyncSource.new

		assert_same draft, draft.copy_from!(source)
	end

	test "copy_to! returns the destination" do
		draft = DraftSyncSource.new(name: "Alpha")
		dest  = SyncSource.new

		assert_same dest, draft.copy_to!(dest)
	end
end

# =============================================================================
# Publishable
# =============================================================================
class PublishableConcernTest < ConcernsBaseTest
	test "new_publication? reflects published presence" do
		draft = DraftPubSource.new
		assert draft.new_publication?
		assert draft.published_class

		source = PubSource.create!(name: "Original")
		linked = DraftPubSource.create!(name: "Draft", published: source)
		refute linked.new_publication?
	end

	test "published? is false without a published record" do
		refute DraftPubSource.new.published?
	end

	test "ready_for_commit? reflects validity" do
		draft = DraftPubSource.new
		draft.define_singleton_method(:valid?) { false }

		refute draft.ready_for_commit?
	end

	test "build_from! creates a persisted draft linked to source" do
		source = PubSource.create!(name: "Alpha", notes: "Body")
		draft  = DraftPubSource.build_from!(source)

		assert draft.persisted?
		assert_equal source,    draft.published
		assert_equal "Alpha",   draft.name
		assert_equal "Body",    draft.notes
	end

	test "publish! creates a new published record when none exists" do
		draft = DraftPubSource.create!(name: "Alpha", notes: "Body")
		published = draft.publish!

		assert published.persisted?
		assert_equal "Alpha", published.name
		assert_equal "Body",  published.notes
		# the draft must point back at the newly created record
		assert_equal published, draft.reload.published
	end

	test "publish! does not create a second published record" do
		draft = DraftPubSource.create!(name: "One")

		first = draft.publish!
		second = draft.publish!

		assert_equal first.id, second.id
		assert_equal 1, PubSource.count
	end

	test "publish! updates an existing published record" do
		source = PubSource.create!(name: "Alpha", notes: "First")
		draft  = DraftPubSource.create!(
			name: "Draft", notes: "Updated", published: source
		)
		published = draft.publish!

		assert_equal source.id, published.id
		assert_equal "Updated", published.reload.notes
	end

	test "publish! raises ActiveRecord::RecordInvalid when invalid" do
		draft = DraftPubSource.new
		# Simulate "not ready"
		draft.define_singleton_method(:ready_for_commit?) { false }

		assert_raises(ActiveRecord::RecordInvalid) { draft.publish! }
		assert_equal 0, PubSource.count
	end

	test "publish! links draft to newly created published object" do
		draft = DraftPubSource.create!(name: "Alpha")

		published = draft.publish!

		assert_equal published, draft.reload.published
	end

	test "publish! returns the canonical object" do
		draft = DraftPubSource.create!(name: "Alpha")

		published = draft.publish!

		assert_instance_of PubSource, published
	end

	test "publish! preserves published identity" do
		source = PubSource.create!
		draft = DraftPubSource.build_from!(source)

		published = draft.publish!

		assert_equal source.id, published.id
		assert_equal source.id, draft.reload.published_id
	end
end

# =============================================================================
# Draftable
# =============================================================================
class DraftableConcernTest < ConcernsBaseTest
	test "draft_class returns the draft class" do
		assert_equal DraftPubSource, PubSource.draft_class
		assert_equal DraftPubSource, PubSource.new.draft_class
	end

	test "build_draft! copies the source" do
		source = PubSource.create!(
			name: "Alpha",
			notes: "Body"
		)

		draft = source.build_draft!

		assert_equal source, draft.published
		assert_equal source.name, draft.name
		assert_equal source.notes, draft.notes
	end

	test "build_draft! creates a persisted draft from the source" do
		source = PubSource.create!(name: "Alpha", notes: "Payload")
		draft  = source.build_draft!

		assert_kind_of DraftPubSource, draft
		assert draft.persisted?
		assert_equal source,    draft.published
		assert_equal "Alpha",   draft.name
		assert_equal "Payload", draft.notes
	end

	test "build_draft! returns a new draft every call" do
		source = PubSource.create!(name: "Alpha", notes: "Payload")
		a = source.build_draft!
		b = source.build_draft!

		refute_equal a.id, b.id
		assert_equal source, a.published
		assert_equal source, b.published
	end
end
