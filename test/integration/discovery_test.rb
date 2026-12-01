require "test_helper"

class DiscoveryTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(username: "writer", email: "private@example.test", password: "example-password")
    @post = @user.posts.create!(body: "<script>alert(1)</script>\nHello")
    @headers = { "Accept" => ActivityPub::Documents::MEDIA_TYPE }
  end

  test "WebFinger, Person, Note and outbox agree on stable public identities" do
    get "/.well-known/webfinger", params: { resource: "acct:Writer@example.test" }
    assert_equal "application/jrd+json", response.media_type
    actor_url = JSON.parse(response.body).fetch("links").first.fetch("href")
    get actor_url, headers: @headers
    assert_response :ok
    actor = JSON.parse(response.body)
    assert_equal actor_url, actor.fetch("id")
    assert_equal actor_url, actor.dig("publicKey", "owner")
    assert_equal "Person", actor.fetch("type")
    refute_includes response.body, @user.email
    refute_includes response.body, "PRIVATE KEY"

    get post_path(@post), headers: { "Accept" => ActivityPub::Documents::LD_MEDIA_TYPE }
    assert_equal ActivityPub::Documents::MEDIA_TYPE, response.media_type
    note = JSON.parse(response.body)
    assert_equal actor_url, note.fetch("attributedTo")
    assert_equal "<p>&lt;script&gt;alert(1)&lt;/script&gt;<br>Hello</p>", note.fetch("content")

    get actor.fetch("outbox")
    get JSON.parse(response.body).fetch("first")
    assert_equal note.fetch("id"), JSON.parse(response.body).dig("orderedItems", 0, "object", "id")
  end

  test "WebFinger rejects a foreign host and actor URLs serve HTML in a browser" do
    get "/.well-known/webfinger", params: { resource: "acct:writer@elsewhere.test" }
    assert_response :not_found
    get profile_path(@user.username), headers: { "Accept" => "text/html" }
    assert_select "h1", "@writer"
    assert_select 'link[rel="alternate"][type="application/activity+json"]'
  end
end
