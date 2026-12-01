class ActivityPubDelivery < ApplicationRecord
  MAX_ATTEMPTS = 7

  belongs_to :activity_pub_follower, inverse_of: :deliveries

  scope :pending, -> { where(delivered_at: nil, failed_at: nil) }

  def self.deliver_next
    transaction do
      resolved = where(activity_type: "Accept").where.not(delivered_at: nil)
        .or(where(activity_type: "Accept").where.not(failed_at: nil))
      ready = pending.where(activity_type: "Accept")
        .or(pending.where(activity_pub_follower_id: resolved.select(:activity_pub_follower_id)))
        .or(pending.where(activity_pub_follower_id: ActivityPubFollower.where.not(revoked_at: nil).select(:id)))
      delivery = ready.where(next_attempt_at: ..Time.current).order(:next_attempt_at, :id)
        .lock("FOR UPDATE SKIP LOCKED").first
      delivery&.deliver!
    end
  end

  def deliver!
    follower = activity_pub_follower
    if follower.revoked_at?
      update!(failed_at: Time.current, last_error: "Follow revoked")
    elsif activity_type != "Accept" && !follower.deliveries.where(activity_type: "Accept").where.not(delivered_at: nil).exists?
      update!(failed_at: Time.current, last_error: "Follow acceptance could not be delivered")
    else
      ActivityPub::Transport.deliver(follower.user, follower.inbox_url, document)
      update!(delivered_at: Time.current, attempts: attempts + 1, last_error: nil)
    end
  rescue ActivityPub::Transport::Error => error
    count = attempts + 1
    update!(
      attempts: count,
      last_error: error.message,
      next_attempt_at: Time.current + (2**count).minutes,
      failed_at: (Time.current if count >= MAX_ATTEMPTS)
    )
  end
end
