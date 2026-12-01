require "test_helper"

class InboxTest < ActionDispatch::IntegrationTest
  ACTOR = "https://peer.example/users/remote"
  INBOX = "#{ACTOR}/inbox"
  FOLLOW = "#{ACTOR}#follow-one"

  setup do
    @user = User.create!(username: "writer", email: "writer@example.test", password: "example-password")
    @key = OpenSSL::PKey::RSA.generate(2048)
    @follow = { "type" => "Follow", "id" => FOLLOW, "actor" => ACTOR,
                "object" => ActivityPub::Documents.actor_id(@user) }
    @remote = {
      "id" => ACTOR, "inbox" => INBOX,
      "publicKey" => { "id" => "#{ACTOR}#main-key", "owner" => ACTOR, "publicKeyPem" => @key.public_key.to_pem }
    }
  end

  test "a verified follow is recorded once, accepted, and delivered new posts until undone" do
    assert_difference "ActivityPubFollower.count", 1 do
      send_activity(@follow)
      assert_response :accepted
      send_activity(@follow)
      assert_response :accepted
    end

    message = @user.posts.create!(body: "Hello from Rails")
    deliveries = []
    transport = ->(user, inbox, document) { deliveries << [ user.id, inbox, document ] }
    with_transport(:deliver, transport) do
      2.times { assert ActivityPubDelivery.deliver_next }
    end
    assert_equal [ "Accept", "Create" ], deliveries.map { |entry| entry.last.fetch("type") }
    assert_equal [ INBOX ], deliveries.map { |entry| entry[1] }.uniq
    assert_equal ActivityPub::Documents.url(post_path(message)), deliveries.last.last.dig("object", "id")

    send_activity({ "type" => "Undo", "id" => "#{ACTOR}#undo", "actor" => ACTOR, "object" => @follow })
    assert_response :accepted
    assert_empty @user.activity_pub_followers.active
    send_activity(@follow)
    assert_response :accepted
    assert_no_difference "ActivityPubDelivery.count" do
      @user.posts.create!(body: "No further delivery")
    end
  end

  test "a changed body and a key owned by someone else are rejected" do
    assert_no_difference "ActivityPubFollower.count" do
      send_activity(@follow, tamper: true)
      assert_response :unauthorized
      @remote["publicKey"]["owner"] = "https://someone.example/actor"
      send_activity(@follow)
      assert_response :unauthorized
    end
  end

  test "delivery rejects local endpoints before sending a request" do
    assert_raises(ActivityPub::Transport::Error) do
      ActivityPub::Transport.request(:get, "https://127.0.0.1/actor", @user)
    end
  end

  private

  def with_transport(name, replacement)
    transport = ActivityPub::Transport
    original = transport.method(name)
    transport.define_singleton_method(name, replacement)
    yield
  ensure
    transport.define_singleton_method(name, original)
  end

  def send_activity(activity, tamper: false)
    target = inbox_path(@user.username)
    body = activity.to_json
    names = ActivityPub::HttpSignature::POST_HEADERS
    values = { "host" => "example.test", "date" => Time.now.httpdate,
               "digest" => ActivityPub::HttpSignature.digest(body) }
    message = ActivityPub::HttpSignature.signing_string(names, "POST", target, values)
    signature = Base64.strict_encode64(@key.sign("SHA256", message))
    headers = {
      "Host" => "example.test", "Content-Type" => ActivityPub::Documents::MEDIA_TYPE,
      "Date" => values.fetch("date"), "Digest" => values.fetch("digest"),
      "Signature" => %(keyId="#{ACTOR}#main-key",headers="#{names.join(" ")}",signature="#{signature}")
    }

    remote = @remote
    with_transport(:actor, ->(*) { remote }) do
      post target, params: (tamper ? body + " " : body), headers: headers
    end
  end
end
