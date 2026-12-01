class InboxesController < ActionController::API
  MAX_BODY_BYTES = 64.kilobytes

  def create
    body = request.body.read(MAX_BODY_BYTES + 1).to_s
    return head :content_too_large if body.bytesize > MAX_BODY_BYTES
    return head :unsupported_media_type unless [ ActivityPub::Documents::MEDIA_TYPE, "application/ld+json", "application/json" ].include?(request.media_type)

    activity = JSON.parse(body)
    return head :bad_request unless activity.is_a?(Hash)
    return head :accepted unless [ "Follow", "Undo" ].include?(activity["type"])

    user = User.find_by!(username: request.path_parameters.fetch(:username))
    actor = ActivityPub::Transport.https_uri(activity["actor"])
    return head :bad_request unless actor && actor.fragment.nil?
    return head :bad_request unless valid_activity_id?(activity["id"], actor)

    target = activity["object"]
    follow_id = if activity["type"] == "Follow"
      return head :bad_request unless activity_object_id(target) == ActivityPub::Documents.actor_id(user)
      activity["id"]
    else
      if target.is_a?(Hash)
        return head :bad_request unless target["type"] == "Follow" && target["actor"] == actor.to_s &&
          activity_object_id(target["object"]) == ActivityPub::Documents.actor_id(user)
      end
      activity_object_id(target)
    end
    return head :bad_request unless valid_activity_id?(follow_id, actor)

    document = nil
    verified = ActivityPub::HttpSignature.verified?(request, body) do |key_id|
      next unless valid_activity_id?(key_id, actor)

      document = ActivityPub::Transport.actor(user, activity["actor"])
      key = Array.wrap(document["publicKey"]).find do |entry|
        entry.is_a?(Hash) && entry["id"] == key_id && entry["owner"] == activity["actor"]
      end
      OpenSSL::PKey.read(key["publicKeyPem"]) if key && key["publicKeyPem"].is_a?(String)
    end
    return head :unauthorized unless verified

    inbox = ActivityPub::Transport.https_uri(document["inbox"])
    return head :bad_request unless same_origin?(inbox, actor) && inbox.fragment.nil?

    follows = ActivityPub::FollowRequests.new(user, activity["actor"], document["inbox"])
    activity["type"] == "Follow" ? follows.follow(follow_id) : follows.undo(follow_id)
    head :accepted
  rescue JSON::ParserError
    head :bad_request
  rescue ActivityPub::Transport::Error
    head :bad_gateway
  end

  private

  def valid_activity_id?(id, actor)
    same_origin?(ActivityPub::Transport.https_uri(id), actor)
  end

  def same_origin?(uri, actor)
    uri && uri.hostname.casecmp?(actor.hostname) && uri.port == actor.port
  end

  def activity_object_id(object)
    object.is_a?(Hash) ? object["id"] : object
  end
end
