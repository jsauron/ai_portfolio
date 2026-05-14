require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "should get home" do
    get root_url
    assert_response :success
  end

  test "home stays available when project links cannot be loaded" do
    original_find_by = Project.method(:find_by)
    Project.define_singleton_method(:find_by) do |*|
      raise ActiveRecord::ConnectionNotEstablished, "db down"
    end

    begin
      get root_url
    ensure
      Project.define_singleton_method(:find_by, original_find_by)
    end

    assert_response :success
  end
end
