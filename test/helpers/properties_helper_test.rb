require "test_helper"

class PropertiesHelperTest < ActionView::TestCase
  test "the WhatsApp link uses the phone of the listing's own agent" do
    url = property_whatsapp_url(properties(:sample_house))

    assert_match %r{\Ahttps://wa\.me/254700000002\?text=}, url
  end

  test "a listing owned by someone else points at that person's phone" do
    url = property_whatsapp_url(properties(:sample_land))

    assert_match %r{\Ahttps://wa\.me/254700000001\?text=}, url
  end

  test "the call link is a tel link for the listing's agent" do
    assert_equal "tel:+254700000002", agent_tel_url(properties(:sample_house))
  end
end
