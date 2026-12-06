require "test_helper"

class Admin::PropertyOwnershipTest < ActionDispatch::IntegrationTest
  LAND = { title: "SAMPLE plot", kind: "land", location: "Sample location",
           land_size: "0.5", land_size_unit: "acres" }.freeze

  test "an agent's new listing belongs to that agent" do
    sign_in_as users(:agent)

    post admin_properties_url, params: { property: LAND }

    assert_equal users(:agent), Property.find_by!(title: "SAMPLE plot").agent
  end

  test "an agent cannot hand a listing to someone else" do
    sign_in_as users(:agent)

    post admin_properties_url, params: { property: LAND.merge(agent_id: users(:owner).id) }

    assert_equal users(:agent), Property.find_by!(title: "SAMPLE plot").agent
  end

  test "the owner can choose the agent" do
    sign_in_as users(:owner)

    post admin_properties_url, params: { property: LAND.merge(agent_id: users(:agent).id) }

    assert_equal users(:agent), Property.find_by!(title: "SAMPLE plot").agent
  end
end
