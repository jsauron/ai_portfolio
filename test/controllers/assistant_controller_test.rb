require "test_helper"

class AssistantControllerTest < ActionDispatch::IntegrationTest
  test "should get chat" do
    get assistant_chat_url
    assert_response :success
  end
end
