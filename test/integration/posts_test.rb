require "test_helper"

class PostsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(username: "writer", email: "writer@example.test", password: "example-password")
  end

  test "a signed-in user publishes public escaped text" do
    sign_in @user
    assert_difference "Post.count", 1 do
      post posts_path, params: { post: { body: "<script>raw text</script>\nSecond line" } }
    end
    assert_response :see_other
    follow_redirect!
    assert_select ".post-body", text: /<script>raw text<\/script>/
    assert_select ".post-body script", count: 0
    get profile_path(@user.username)
    assert_select ".post", count: 1
  end

  test "anonymous users cannot post and oversized posts are rejected" do
    assert_no_difference "Post.count" do
      post posts_path, params: { post: { body: "hello" } }
      assert_redirected_to new_user_session_path
      sign_in @user
      post posts_path, params: { post: { body: "x" * 501 } }
      assert_response :unprocessable_content
    end
  end
end
