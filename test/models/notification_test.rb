require "test_helper"

class NotificationTest < ActiveSupport::TestCase
  setup do
    @enquiry = enquiries(:sample_enquiry) # on the agent's listing
  end

  test "needs a known kind" do
    notification = Notification.new(recipient: users(:owner), subject: @enquiry, kind: "something_else")

    assert_not notification.valid?
    assert_predicate Notification.new(recipient: users(:owner), subject: @enquiry, kind: "new_enquiry"), :valid?
  end

  test "a person is alerted once per enquiry" do
    Notification.create!(recipient: users(:owner), subject: @enquiry, kind: "new_enquiry")
    again = Notification.new(recipient: users(:owner), subject: @enquiry, kind: "new_enquiry")

    assert_not again.valid?
    assert_predicate Notification.new(recipient: users(:agent), subject: @enquiry, kind: "new_enquiry"), :valid?
  end

  test "starts unread and can be marked read for one person and one enquiry" do
    mine = Notification.create!(recipient: users(:agent), subject: @enquiry, kind: "new_enquiry")
    theirs = Notification.create!(recipient: users(:owner), subject: @enquiry, kind: "new_enquiry")
    other = Notification.create!(recipient: users(:agent), subject: enquiries(:sample_land_enquiry), kind: "new_enquiry")

    assert_not mine.read?

    Notification.mark_read_for(users(:agent), @enquiry)

    assert mine.reload.read?
    assert_not theirs.reload.read?
    assert_not other.reload.read?
  end

  test "people see only their own alerts" do
    mine = Notification.create!(recipient: users(:agent), subject: @enquiry, kind: "new_enquiry")
    theirs = Notification.create!(recipient: users(:owner), subject: @enquiry, kind: "new_enquiry")

    assert_equal [ mine ], Notification.visible_to(users(:agent)).to_a
    assert_equal [ theirs ], Notification.visible_to(users(:owner)).to_a
  end

  test "an agent stops seeing the alert once the listing is no longer theirs" do
    Notification.create!(recipient: users(:agent), subject: @enquiry, kind: "new_enquiry")
    assert_equal 1, Notification.visible_to(users(:agent)).count

    properties(:sample_house).update!(agent: users(:owner))

    assert_equal 0, Notification.visible_to(users(:agent)).count
  end

  test "marking everything read touches only the person's visible alerts" do
    mine = Notification.create!(recipient: users(:agent), subject: @enquiry, kind: "new_enquiry")
    theirs = Notification.create!(recipient: users(:owner), subject: @enquiry, kind: "new_enquiry")

    Notification.mark_all_read_for(users(:agent))

    assert mine.reload.read?
    assert_not theirs.reload.read?
  end

  test "unread and newest_first" do
    older = Notification.create!(recipient: users(:owner), subject: @enquiry, kind: "new_enquiry", created_at: 2.days.ago)
    newer = Notification.create!(recipient: users(:owner), subject: enquiries(:sample_land_enquiry), kind: "new_enquiry")
    older.update!(read_at: Time.current)

    assert_equal [ newer ], Notification.unread.to_a
    assert_equal [ newer, older ], Notification.newest_first.to_a
  end

  test "describes itself from its enquiry" do
    notification = Notification.new(recipient: users(:owner), subject: @enquiry, kind: "new_enquiry")

    assert_equal "New enquiry from SAMPLE Buyer", notification.text.headline
  end

  test "removing an enquiry removes its alerts and their deliveries" do
    notification = Notification.create!(recipient: users(:owner), subject: @enquiry, kind: "new_enquiry")
    notification.deliveries.create!(channel: "email")

    assert_difference [ "Notification.count", "NotificationDelivery.count" ], -1 do
      @enquiry.destroy!
    end
  end
end
