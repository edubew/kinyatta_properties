require "test_helper"

class InteractionTest < ActiveSupport::TestCase
  setup do
    @contact = Contact.create!(agent: users(:agent), name: "SAMPLE Lead", phone: "0712345678")
  end

  test "a logged call needs to say what happened" do
    interaction = @contact.interactions.build(kind: "call", user: users(:agent))

    assert_not interaction.valid?
    assert_includes interaction.errors.attribute_names, :body

    interaction.body = "Wants a three bedroom in Kilimani"
    assert_predicate interaction, :valid?
    assert_in_delta Time.current.to_f, interaction.occurred_at.to_f, 5
  end

  test "rejects a kind that does not exist" do
    interaction = @contact.interactions.build(kind: "telepathy", body: "Hm")

    assert_not interaction.valid?
    assert_includes interaction.errors.attribute_names, :kind
  end

  test "only some kinds can be logged by hand" do
    assert_empty Interaction::LOGGABLE_KINDS - Interaction::KINDS.keys
    assert_not_includes Interaction::LOGGABLE_KINDS, "stage_change"
    assert_not_includes Interaction::LOGGABLE_KINDS, "assignment"
    assert_not_includes Interaction::LOGGABLE_KINDS, "enquiry"
  end

  test "a stage change must name the stage it moved to" do
    interaction = @contact.interactions.build(kind: "stage_change", from_stage: "new_lead")

    assert_not interaction.valid?
    assert_includes interaction.errors.attribute_names, :to_stage

    interaction.to_stage = "bogus"
    assert_not interaction.valid?
  end

  test "an entry cannot be dated in the future" do
    interaction = @contact.interactions.build(kind: "note", body: "Later", occurred_at: 2.days.from_now)

    assert_not interaction.valid?
    assert_includes interaction.errors.attribute_names, :occurred_at
  end

  test "a saved entry can be neither changed nor deleted" do
    interaction = @contact.interactions.create!(kind: "note", body: "Original", user: users(:agent))

    assert_raises(ActiveRecord::ReadOnlyRecord) { interaction.update!(body: "Rewritten") }
    assert_raises(ActiveRecord::ReadOnlyRecord) { interaction.destroy }
    assert_equal "Original", interaction.reload.body
  end

  test "a contact with history cannot be deleted" do
    @contact.interactions.create!(kind: "note", body: "Original", user: users(:agent))

    assert_not @contact.destroy
    assert Contact.exists?(@contact.id)
  end

  test "the newest entry comes first" do
    older = @contact.interactions.create!(kind: "note", body: "Older", occurred_at: 2.days.ago)
    newer = @contact.interactions.create!(kind: "note", body: "Newer", occurred_at: 1.hour.ago)

    assert_equal [ newer, older ], @contact.interactions.newest_first.to_a
  end
end
