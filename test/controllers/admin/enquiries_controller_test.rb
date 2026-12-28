require "test_helper"

class Admin::EnquiriesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:owner) }

  test "lists enquiries" do
    get admin_enquiries_url

    assert_response :success
    assert_select "td", /SAMPLE Buyer/
  end

  test "updates the status" do
    enquiry = enquiries(:sample_enquiry)

    patch admin_enquiry_url(enquiry), params: { enquiry: { status: "contacted" } }

    assert_equal "contacted", enquiry.reload.status
  end

  test "filters enquiries by status" do
    sign_in_as users(:owner)

    get admin_enquiries_url, params: { status: "pending" }

    assert_response :success
    assert_select "a[href=?]", admin_enquiry_path(enquiries(:sample_enquiry))
    assert_select "a[href=?]", admin_enquiry_path(enquiries(:sample_land_enquiry))
  end

  test "searches enquiries by customer name" do
    sign_in_as users(:owner)

    get admin_enquiries_url, params: { q: "SAMPLE Buyer" }

    assert_response :success
    assert_select "a[href=?]", admin_enquiry_path(enquiries(:sample_enquiry))
    assert_select "a[href=?]", admin_enquiry_path(enquiries(:sample_land_enquiry)), count: 0
  end

  test "ignores an invalid enquiry status filter" do
    sign_in_as users(:owner)

    get admin_enquiries_url, params: { status: "unknown" }

    assert_response :success
    assert_select "a[href=?]", admin_enquiry_path(enquiries(:sample_enquiry))
    assert_select "a[href=?]", admin_enquiry_path(enquiries(:sample_land_enquiry))
  end

  test "shows what the customer asked for" do
    enquiry = enquiries(:sample_enquiry)
    enquiry.update!(interest: "buy", property_kind: "house", areas: "Karen", budget: "up_to_50m", min_bedrooms: 3)

    get admin_enquiry_url(enquiry)

    assert_response :success
    assert_select ".enquiry-brief dt", "Budget"
    assert_select ".enquiry-brief dd", "Up to KES 50M"
    assert_select ".enquiry-brief dd", "3+"
  end

  test "leaves out the brief panel when none was filled in" do
    get admin_enquiry_url(enquiries(:sample_enquiry))

    assert_response :success
    assert_select ".enquiry-brief", count: 0
  end

  test "saving an enquiry as a contact notes the source and puts the enquiry in its history" do
    enquiry = enquiries(:sample_enquiry)

    assert_difference [ "Contact.count", "Interaction.count" ], 1 do
      post save_contact_admin_enquiry_url(enquiry)
    end

    contact = enquiry.reload.contact
    assert_equal "website", contact.source
    assert_equal "buyer", contact.contact_type
    assert_equal "new_lead", contact.stage

    entry = contact.interactions.sole
    assert_equal "enquiry", entry.kind
    assert_equal enquiry, entry.enquiry
    assert_nil entry.user
    assert_equal enquiry.created_at.to_i, entry.occurred_at.to_i
    assert_includes entry.body, "SAMPLE: Is this still available?"
  end

  test "an enquiry about selling is saved as a seller" do
    enquiry = enquiries(:sample_enquiry)
    enquiry.update!(interest: "sell")

    post save_contact_admin_enquiry_url(enquiry)

    assert_equal "seller", enquiry.reload.contact.contact_type
  end

  test "an existing contact with the same phone number is linked and gets the enquiry in its history" do
    enquiry = enquiries(:sample_enquiry)
    existing = Contact.create!(agent: users(:owner), name: "SAMPLE Existing", phone: enquiry.phone, contact_type: "buyer")

    assert_no_difference "Contact.count" do
      assert_difference "Interaction.count", 1 do
        post save_contact_admin_enquiry_url(enquiry)
      end
    end

    assert_equal existing, enquiry.reload.contact
    assert_equal [ "enquiry" ], existing.interactions.map(&:kind)
  end

  test "linking an enquiry to a contact puts it in that contact's history once" do
    enquiry = enquiries(:sample_enquiry)
    contact = Contact.create!(agent: users(:owner), name: "SAMPLE Existing", phone: "0733000009", contact_type: "buyer")

    2.times { patch link_contact_admin_enquiry_url(enquiry), params: { contact_id: contact.id } }

    assert_equal contact, enquiry.reload.contact
    assert_equal [ "enquiry" ], contact.interactions.map(&:kind)
  end

  test "unlinking an enquiry leaves the history alone" do
    enquiry = enquiries(:sample_enquiry)
    contact = Contact.create!(agent: users(:owner), name: "SAMPLE Existing", phone: "0733000009", contact_type: "buyer")
    patch link_contact_admin_enquiry_url(enquiry), params: { contact_id: contact.id }

    patch link_contact_admin_enquiry_url(enquiry), params: { contact_id: "" }

    assert_nil enquiry.reload.contact
    assert_equal 1, contact.interactions.count
  end

  test "an enquiry with a very long message can still be saved as a contact" do
    enquiry = enquiries(:sample_enquiry)
    enquiry.update_columns(message: "a" * 2000)

    assert_difference "Contact.count", 1 do
      post save_contact_admin_enquiry_url(enquiry)
    end

    entry = enquiry.reload.contact.interactions.sole
    assert_operator entry.body.length, :<=, Interaction::BODY_LIMIT
  end
end
