require "test_helper"

class Admin::DashboardScopingTest < ActionDispatch::IntegrationTest
  setup do
    @on_house = enquiries(:sample_enquiry)
    @on_land = enquiries(:sample_land_enquiry)
  end

  test "an agent's overview counts and lists only their own work" do
    agent = users(:agent)
    sign_in_as agent

    get admin_root_url

    assert_response :success
    assert_select ".stat:nth-child(1) .stat__value", text: Property.visible_to(agent).published.count.to_s
    assert_select ".stat:nth-child(2) .stat__value", text: Property.visible_to(agent).draft.count.to_s
    assert_select ".stat:nth-child(3) .stat__value", text: "1"
    assert_select "a[href=?]", admin_enquiry_path(@on_house)
    assert_select "a[href=?]", admin_enquiry_path(@on_land), count: 0
  end

  test "the owner's overview counts and lists everything" do
    sign_in_as users(:owner)

    get admin_root_url

    assert_response :success
    assert_select ".stat:nth-child(3) .stat__value", text: "2"
    assert_select "a[href=?]", admin_enquiry_path(@on_house)
    assert_select "a[href=?]", admin_enquiry_path(@on_land)
  end

  test "the overview shows the latest enquiries heading" do
    sign_in_as users(:owner)

    get admin_root_url

    assert_select "h2", text: "Latest enquiries"
  end

  test "the lead pipeline counts only the contacts the person can see" do
    Contact.create!(agent: users(:agent), name: "SAMPLE Agent Lead", phone: "0712345101", contact_type: "buyer", stage: "viewing")
    Contact.create!(agent: users(:owner), name: "SAMPLE Owner Lead", phone: "0722345102", contact_type: "buyer")

    sign_in_as users(:agent)
    get admin_root_url

    assert_select ".lead-funnel__stage", text: /1\s+Viewing arranged/
    assert_select ".lead-funnel__stage", text: /0\s+New lead/
  end

  test "the owner's lead pipeline counts every contact" do
    Contact.create!(agent: users(:agent), name: "SAMPLE Agent Lead", phone: "0712345101", contact_type: "buyer", stage: "viewing")
    Contact.create!(agent: users(:owner), name: "SAMPLE Owner Lead", phone: "0722345102", contact_type: "buyer")

    sign_in_as users(:owner)
    get admin_root_url

    assert_select ".lead-funnel__stage", text: /1\s+Viewing arranged/
    assert_select ".lead-funnel__stage", text: /1\s+New lead/
  end

  test "the lead pipeline says so when there are no contacts yet" do
    sign_in_as users(:owner)

    get admin_root_url

    assert_select ".lead-funnel .admin-empty-state h3", text: "No contacts yet"
    assert_select ".lead-funnel__stage", count: 0
  end

  test "the lead pipeline links to the quiet leads" do
    Contact.create!(
      agent: users(:agent), name: "SAMPLE Cold Lead", phone: "0712345104",
      contact_type: "buyer", created_at: 10.days.ago
    )

    sign_in_as users(:agent)
    get admin_root_url

    assert_select ".lead-funnel__attention-link[href=?]", admin_pipeline_path(attention: 1), text: "1 lead needs attention"
  end

  test "the lead pipeline is calm when every open lead has been touched" do
    Contact.create!(agent: users(:agent), name: "SAMPLE Fresh Lead", phone: "0712345105", contact_type: "buyer")

    sign_in_as users(:agent)
    get admin_root_url

    assert_select ".lead-funnel__attention--clear"
    assert_select ".lead-funnel__attention-link", count: 0
  end
end
