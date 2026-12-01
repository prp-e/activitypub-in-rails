require "test_helper"

class RegistrationTest < ActionDispatch::IntegrationTest
  test "registration stores a normalized username alongside the email" do
    get new_user_registration_path
    assert_select "input[name='user[username]']"
    assert_difference "User.count", 1 do
      post user_registration_path, params: {
        user: { username: " Alice ", email: "alice@example.test",
                password: "example-password", password_confirmation: "example-password" }
      }
    end
    assert_redirected_to root_path
    assert_equal "alice", User.find_by!(email: "alice@example.test").username
  end

  test "invalid usernames cannot register" do
    assert_no_difference "User.count" do
      post user_registration_path, params: {
        user: { username: "a/b", email: "invalid@example.test",
                password: "example-password", password_confirmation: "example-password" }
      }
    end
    assert_response :unprocessable_content
  end
end
