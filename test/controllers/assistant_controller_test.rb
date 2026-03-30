require "test_helper"

class AssistantControllerTest < ActionDispatch::IntegrationTest
  test "should post chat" do
    fake_result = AssistantChatResult.ok(reply: "Bonjour !", session_ctx: nil)
    original = AssistantChatService.method(:call)

    AssistantChatService.define_singleton_method(:call) { |**_| fake_result }
    begin
      post assistant_chat_url,
           params: { message: "bonjour" }.to_json,
           headers: { "Content-Type" => "application/json" }

      assert_response :success
      body = JSON.parse(response.body)
      assert_equal "Bonjour !", body["reply"]
    ensure
      AssistantChatService.define_singleton_method(:call, original)
    end
  end
end
