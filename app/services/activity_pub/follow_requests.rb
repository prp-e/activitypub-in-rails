module ActivityPub
  class FollowRequests
    def initialize(user, remote_actor, inbox_url)
      @user = user
      @remote_actor = remote_actor
      @inbox_url = inbox_url
    end

    def follow(activity_id)
      @user.with_lock do
        return if followers.exists?(follow_id: activity_id)

        followers.active.update_all(revoked_at: Time.current)
        follower = followers.create!(actor_id: @remote_actor, follow_id: activity_id, inbox_url: @inbox_url)
        follower.enqueue!(
          "@context" => Documents::CONTEXT,
          id: "#{Documents.actor_id(@user)}/accepts/#{follower.id}",
          type: "Accept", actor: Documents.actor_id(@user), to: [ @remote_actor ],
          object: { id: activity_id, type: "Follow", actor: @remote_actor, object: Documents.actor_id(@user) }
        )
      end
    end

    def undo(activity_id)
      @user.with_lock do
        follower = followers.find_or_initialize_by(follow_id: activity_id)
        follower.inbox_url ||= @inbox_url
        follower.revoked_at ||= Time.current
        follower.save!
      end
    end

    private

    def followers
      @user.activity_pub_followers.where(actor_id: @remote_actor)
    end
  end
end
