require "test_helper"

class AssistantControllerTest < ActionDispatch::IntegrationTest
  test "should post chat" do
    post assistant_chat_url,
         params: { message: "bonjour" }.to_json,
         headers: { "Content-Type" => "application/json" }
    assert_response :success
  end
end
