module ActivityPub
  module Documents
    CONTEXT = "https://www.w3.org/ns/activitystreams"
    PUBLIC = "#{CONTEXT}#Public"
    MEDIA_TYPE = "application/activity+json"
    LD_MEDIA_TYPE = "application/ld+json; profile=\"#{CONTEXT}\""

    module_function

    def origin
      Rails.application.config.x.activity_pub_origin
    end

    def authority
      origin.port == origin.default_port ? origin.host : "#{origin.host}:#{origin.port}"
    end

    def url(path)
      "#{origin}#{path}"
    end

    def actor_id(user)
      url(routes.profile_path(user.username))
    end

    def handle(user)
      "@#{user.username}@#{authority}"
    end

    def key_id(user)
      "#{actor_id(user)}#main-key"
    end

    def actor(user)
      id = actor_id(user)
      {
        "@context" => [ CONTEXT, "https://w3id.org/security/v1" ],
        id: id, type: "Person", preferredUsername: user.username, name: user.username,
        url: id, inbox: "#{id}/inbox", outbox: "#{id}/outbox", followers: "#{id}/followers",
        following: "#{id}/following", manuallyApprovesFollowers: false, published: user.created_at.utc.iso8601,
        publicKey: { id: key_id(user), owner: id, publicKeyPem: user.activity_pub_key.public_key.to_pem }
      }
    end

    def note(post)
      id = url(routes.post_path(post))
      author = actor_id(post.user)
      text = ERB::Util.html_escape(post.body).gsub(/\r\n?|\n/, "<br>")
      {
        "@context" => CONTEXT,
        id: id, type: "Note", url: id, attributedTo: author, content: "<p>#{text}</p>",
        published: post.created_at.utc.iso8601, to: [ PUBLIC ], cc: [ "#{author}/followers" ]
      }
    end

    def create(post)
      object = note(post).except("@context")
      {
        "@context" => CONTEXT,
        id: "#{object.fetch(:id)}/activity", type: "Create", actor: object.fetch(:attributedTo),
        published: object.fetch(:published), to: object.fetch(:to), cc: object.fetch(:cc), object: object
      }
    end

    def routes
      Rails.application.routes.url_helpers
    end
  end
end
