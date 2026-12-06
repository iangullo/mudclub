# test/models/document_test.rb
require "test_helper"

class DocumentTest < ActiveSupport::TestCase
	# Known fixture: test/fixtures/clubs.yml -> :test_club, :north
	# No documents or registrations fixtures exist → we build them in-test.
	# No people fixture required: single_owner only checks *_id presence.

	setup do
		@club              = clubs(:test_club)
		@north             = clubs(:north)
		@club_kind         = kind_key_for(Club)
		@person_kind       = kind_key_for(Person)
		@registration_kind = kind_key_for(Registration)
	end

	# --- helpers --------------------------------------------------------
	def attach_pdf(doc)
		doc.file.attach(
			io: StringIO.new("dummy-#{SecureRandom.hex(4)}"),
			filename: "test.pdf",
			content_type: "application/pdf"
		)
	end

	def build_document(kind: nil, club: nil, person_id: nil, registration_id: nil, status: :draft)
		doc = Document.new(kind: kind || @club_kind, status: status)
		doc.club            = club            if club
		doc.person_id       = person_id       if person_id
		doc.registration_id = registration_id if registration_id
		attach_pdf(doc)
		doc
	end

	def stub_max(n)
		Object.new.tap do |o|
			o.define_singleton_method(:maximum) { |_col| n }
		end
	end

	def fake_with(key, value)
		Object.new.tap do |o|
			o.define_singleton_method(:[]) { |k| k == key ? value : nil }
		end
	end

	# `option_list` returns [[label, key], …]. Extract the key, but stay
	# defensive in case the shape ever changes to bare keys.
	def kind_key_for(owner_class)
		entry = Document.kind_list(owner_class.new).first
		entry.is_a?(Array) ? entry.last : entry
	end

	# ====================================================================
	# Associations
	# ====================================================================
	test "belongs_to :club (optional)" do
		assoc = Document.reflect_on_association(:club)
		assert_equal :belongs_to, assoc.macro
		assert assoc.options[:optional]
	end

	test "belongs_to :person (optional)" do
		assoc = Document.reflect_on_association(:person)
		assert_equal :belongs_to, assoc.macro
		assert assoc.options[:optional]
	end

	test "belongs_to :registration (optional)" do
		assoc = Document.reflect_on_association(:registration)
		assert_equal :belongs_to, assoc.macro
		assert assoc.options[:optional]
	end

	test "superseded_by -> Document (optional)" do
		assoc = Document.reflect_on_association(:superseded_by)
		assert_equal "Document", assoc.class_name
		assert assoc.options[:optional]
	end

	test "has_one_attached :file" do
		doc = build_document(club: @club)
		assert doc.file.respond_to?(:attach)
		assert doc.file.respond_to?(:attached?)
	end

	# ====================================================================
	# Validations
	# ====================================================================
	test "status defaults to draft" do
		assert_equal "draft", Document.new.status
	end

	test "invalid without kind" do
		doc = Document.new(status: :draft, club: @club)
		attach_pdf(doc)
		refute doc.valid?
		assert doc.errors[:kind].any?
	end

	test "invalid without status" do
		doc = build_document(club: @club)
		doc.status = nil
		refute doc.valid?
		assert doc.errors[:status].any?
	end

	test "invalid without file" do
		doc = Document.new(kind: @club_kind, status: :draft, club: @club)
		refute doc.valid?
		assert doc.errors[:file].any?
	end

	# ---- single_owner --------------------------------------------------
	test "single_owner: valid with exactly one club owner" do
		assert build_document(club: @club).valid?
	end

	test "single_owner: valid with exactly one person owner" do
		  assert build_document(kind: @person_kind, person_id: 999).valid?
	end

	test "single_owner: valid with exactly one registration owner" do
		assert build_document(
			kind: :parental_authorization,
			registration_id: SecureRandom.uuid
		).valid?
	end

	test "single_owner: invalid with no owner" do
		doc = build_document
		refute doc.valid?
		assert doc.errors[:base].any?
	end

	test "single_owner: invalid with two owners" do
		doc = build_document(club: @club, person_id: 999)
		refute doc.valid?
		assert doc.errors[:base].any?
	end

	# ====================================================================
	# Versioning
	# ====================================================================
	test "first versioned create gets version 1" do
		doc = build_document(club: @club)
		with_stub(doc, :versioned?, true) { doc.save! }
		assert_equal 1, doc.version
	end

	test "second versioned create gets version 2" do
		a = build_document(club: @club)
		with_stub(a, :versioned?, true) { a.save! }

		b = build_document(club: @club)
		with_stub(b, :versioned?, true) { b.save! }

		assert_equal 1, a.version
		assert_equal 2, b.version
	end

	test "assign_version_number does not touch version when not versioned" do
		doc = build_document(club: @club)
		doc.version = 42
		with_stub(doc, :versioned?, false) { doc.save! }
		assert_equal 42, doc.version
	end

	test "#next_version_number returns 1 when not versioned" do
		doc = build_document(club: @club)
		with_stub(doc, :versioned?, false) do
			assert_equal 1, doc.next_version_number
		end
	end

	test "#next_version_number returns max sibling + 1" do
		doc = build_document(club: @club)
		with_stub(doc, :versioned?, true) do
			with_stub(doc, :siblings, stub_max(2)) do
				assert_equal 3, doc.next_version_number
			end
		end
	end

	test "#next_version_number returns 1 when no siblings exist" do
		doc = build_document(club: @club)
		with_stub(doc, :versioned?, true) do
			with_stub(doc, :siblings, stub_max(nil)) do
				assert_equal 1, doc.next_version_number
			end
		end
	end

	test "#latest? is false when not versioned" do
		doc = build_document(club: @club)
		doc.version = 3
		with_stub(doc, :versioned?, false) do
			refute doc.latest?
		end
	end

	test "#latest? is true when version equals siblings max" do
		doc = build_document(club: @club)
		doc.version = 3
		with_stub(doc, :versioned?, true) do
			with_stub(doc, :siblings, stub_max(3)) do
				assert doc.latest?
			end
		end
	end

	test "#latest? is false when a newer sibling exists" do
		doc = build_document(club: @club)
		doc.version = 2
		with_stub(doc, :versioned?, true) do
			with_stub(doc, :siblings, stub_max(3)) do
				refute doc.latest?
			end
		end
	end

	# ---- siblings ------------------------------------------------------
	test "#siblings returns none when not versioned" do
		doc = build_document(club: @club)
		with_stub(doc, :versioned?, false) do
			assert_equal Document.none, doc.siblings
		end
	end

	test "#siblings scopes to the same club when club-owned" do
		mine = build_document(club: @club);  mine.save!
		other = build_document(club: @north); other.save!

		with_stub(mine, :versioned?, true) do
			assert_includes mine.siblings, mine
			refute_includes mine.siblings, other
		end
	end

	# ====================================================================
	# kind-driven behaviour
	# ====================================================================
	test "#versioned? delegates to kind_entry" do
		doc = build_document(club: @club)
		entry = Object.new
		def entry.versioned?; true; end
		with_stub(doc, :kind_entry, entry) { assert doc.versioned? }
	end

	test "#multi_document? delegates to kind_entry#multiple?" do
		doc = build_document(club: @club)
		entry = Object.new
		def entry.multiple?; true; end
		with_stub(doc, :kind_entry, entry) { assert doc.multi_document? }
	end

	test "#review_required? is true when workflow == :reviewed" do
		doc = build_document(club: @club)
		entry = Object.new
		def entry.workflow; :reviewed; end
		with_stub(doc, :kind_entry, entry) { assert doc.review_required? }
	end

	test "#review_required? is false otherwise" do
		doc = build_document(club: @club)
		entry = Object.new
		def entry.workflow; :auto; end
		with_stub(doc, :kind_entry, entry) { refute doc.review_required? }
	end

	test "#requires_acceptance? delegates to kind_entry" do
		doc = build_document(club: @club)
		entry = Object.new
		def entry.requires_acceptance?; true; end
		with_stub(doc, :kind_entry, entry) { assert doc.requires_acceptance? }
	end

	test "#file_type delegates to kind_entry" do
		doc = build_document(club: @club)
		entry = Object.new
		def entry.file_type; :pdf; end
		with_stub(doc, :kind_entry, entry) { assert_equal :pdf, doc.file_type }
	end

	# ====================================================================
	# Status transitions
	# ====================================================================
	test "#action_for maps every transition target" do
		doc = build_document(club: @club)
		assert_equal :submit_for_verification, doc.action_for(:pending)
		assert_equal :verify,                  doc.action_for(:verified)
		assert_equal :reject,                  doc.action_for(:rejected)
		assert_equal :activate,                doc.action_for(:active)
		assert_equal :archive,                 doc.action_for(:archived)
		assert_nil   doc.action_for(:bogus)
	end

	test "#allowed_transitions reads Catalog::DocumentStatuses.fetch" do
		doc  = build_document(club: @club)
		fake = fake_with(:transitions, [ :pending ])

		with_stub(Catalog::DocumentStatuses, :fetch, fake) do
			assert_equal [ :pending ], doc.allowed_transitions
		end
	end

	test "#may_transition_to? is true when the target is allowed" do
		doc = build_document(club: @club)
		with_stub(doc, :allowed_transitions, [ :pending ]) do
			assert doc.may_transition_to?(:pending)
		end
	end

	test "#may_transition_to? is false when the target is not allowed" do
		doc = build_document(club: @club)
		with_stub(doc, :allowed_transitions, []) do
			refute doc.may_transition_to?(:active)
		end
	end

	test "#terminal? reflects the catalog flag" do
		doc  = build_document(club: @club)
		fake = fake_with(:terminal, true)
		with_stub(Catalog::DocumentStatuses, :fetch, fake) { assert doc.terminal? }
	end

	test "#editable? reflects the catalog flag" do
		doc  = build_document(club: @club)
		fake = fake_with(:editable, true)
		with_stub(Catalog::DocumentStatuses, :fetch, fake) { assert doc.editable? }
	end

	# ---- *! transition methods -----------------------------------------
	test "#submit_for_verification! moves draft to pending" do
		doc = build_document(club: @club); doc.save!
		with_stub(doc, :allowed_transitions, [ :pending ]) do
			doc.submit_for_verification!
		end
		assert_equal "pending", doc.status
	end

	test "#transition_to! raises ArgumentError for an invalid transition" do
		doc = build_document(club: @club); doc.save!
		with_stub(doc, :allowed_transitions, []) do
			assert_raises(ArgumentError) { doc.submit_for_verification! }
		end
	end

	test "#verify! moves pending to verified and stamps verified_at" do
		doc = build_document(club: @club, status: :pending); doc.save!
		with_stub(doc, :allowed_transitions, [ :verified ]) { doc.verify! }
		assert_equal "verified", doc.status
		assert_not_nil doc.verified_at
	end

	test "#verify! preserves a pre-existing verified_at" do
		earlier = 2.days.ago
		doc = build_document(club: @club, status: :pending)
		doc.verified_at = earlier
		doc.save!

		with_stub(doc, :allowed_transitions, [ :verified ]) { doc.verify! }
		assert_equal earlier.to_i, doc.verified_at.to_i
	end

	test "#reject! moves pending to rejected" do
		doc = build_document(club: @club, status: :pending); doc.save!
		with_stub(doc, :allowed_transitions, [ :rejected ]) { doc.reject! }
		assert_equal "rejected", doc.status
	end

	test "#archive! moves to archived" do
		doc = build_document(club: @club); doc.save!
		with_stub(doc, :allowed_transitions, [ :archived ]) { doc.archive! }
		assert_equal "archived", doc.status
	end

	test "#activate! stamps activated_at and fills verified_at when missing" do
		doc = build_document(club: @club, status: :verified)
		doc.verified_at = nil
		doc.save!

		with_stub(doc, :allowed_transitions, [ :active ]) do
			with_stub(doc, :versioned?, false) { doc.activate! }
		end

		assert_equal "active", doc.status
		assert_not_nil doc.activated_at
		assert_not_nil doc.verified_at
	end

	test "#activate! supersedes active siblings when versioned" do
		old   = build_document(club: @club, status: :active); old.save!
		newer = build_document(club: @club, status: :verified); newer.save!

		with_stub(newer, :allowed_transitions, [ :active ]) do
			with_stub(newer, :versioned?, true) { newer.activate! }
		end

		assert_equal "active", newer.status

		old.reload
		assert_equal "superseded", old.status
		assert_equal newer.id, old.superseded_by_id
		assert_not_nil old.superseded_at
	end

	test "#activate! does NOT supersede siblings when not versioned" do
		old   = build_document(club: @club, status: :active); old.save!
		newer = build_document(club: @club, status: :verified); newer.save!

		with_stub(newer, :allowed_transitions, [ :active ]) do
			with_stub(newer, :versioned?, false) { newer.activate! }
		end

		assert_equal "active", newer.status
		assert_equal "active", old.reload.status
	end

	# ====================================================================
	# Presentation
	# ====================================================================
	test "#status_label delegates to Catalog::DocumentStatuses.val" do
		doc = build_document(club: @club)
		with_stub(Catalog::DocumentStatuses, :val, "Draft") do
			assert_equal "Draft", doc.status_label
		end
	end

	test "#status_color reads .color from the catalog entry" do
		doc  = build_document(club: @club)
		entry = Object.new
		def entry.color; "gray"; end
		with_stub(Catalog::DocumentStatuses, :fetch, entry) do
			assert_equal "gray", doc.status_color
		end
	end

	# ====================================================================
	# File handling
	# ====================================================================
	test "#file_accept returns application/pdf for :pdf" do
		doc = build_document(club: @club)
		with_stub(doc, :file_type, :pdf) do
			assert_equal "application/pdf", doc.file_accept
		end
	end

	test "#file_accept returns image/* for :image" do
		doc = build_document(club: @club)
		with_stub(doc, :file_type, :image) do
			assert_equal "image/*", doc.file_accept
		end
	end

	test "#file_accept returns nil for other file types" do
		doc = build_document(club: @club)
		with_stub(doc, :file_type, :other) do
			assert_nil doc.file_accept
		end
	end

	# ====================================================================
	# Scopes
	# ====================================================================
	test ".current returns only active documents" do
		active = build_document(club: @club, status: :active); active.save!
		draft  = build_document(club: @club, status: :draft);  draft.save!

		assert_includes Document.current, active
		refute_includes Document.current, draft
	end

	test ".for_club filters by club_id" do
		mine  = build_document(club: @club);  mine.save!
		other = build_document(club: @north); other.save!

		assert_includes Document.for_club(@club), mine
		refute_includes Document.for_club(@club), other
	end

	# ====================================================================
	# Owner predicates
	# ====================================================================
	test "#club_document? is true when club_id is present" do
		assert build_document(club: @club).club_document?
	end

	test "#person_document? is true when person_id is present" do
		assert build_document(person_id: 1).person_document?
	end

	test "#registration_document? is true when registration_id is present" do
		assert build_document(
			kind: :parental_authorization,
			registration_id: SecureRandom.uuid
		).registration_document?
	end

	test "#current? is true when active" do
		doc = build_document(club: @club); doc.status = :active
		assert doc.current?
	end

	test "#current? is false otherwise" do
		doc = build_document(club: @club); doc.status = :draft
		refute doc.current?
	end

	# ====================================================================
	# .kind_list bucket mapping
	# ====================================================================
	test ".kind_list maps Club to :club" do
		fake = Object.new
		def fake.option_list(applies_to:); [ applies_to ]; end

		with_stub(Document, :kind_catalog, fake) do
			assert_equal [ :club ], Document.kind_list(Club.new)
		end
	end

	test ".kind_list maps Registration to :registration" do
		fake = Object.new
		def fake.option_list(applies_to:); [ applies_to ]; end

		with_stub(Document, :kind_catalog, fake) do
			assert_equal [ :registration ], Document.kind_list(Registration.new)
		end
	end

	test ".kind_list maps Person to :person" do
		fake = Object.new
		def fake.option_list(applies_to:); [ applies_to ]; end

		with_stub(Document, :kind_catalog, fake) do
			assert_equal [ :person ], Document.kind_list(Person.new)
		end
	end

	test ".kind_list maps User to :person" do
		fake = Object.new
		def fake.option_list(applies_to:); [ applies_to ]; end

		with_stub(Document, :kind_catalog, fake) do
			assert_equal [ :person ], Document.kind_list(User.new)
		end
	end
end
