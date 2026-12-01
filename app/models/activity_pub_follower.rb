class ActivityPubFollower < ApplicationRecord
  belongs_to :user
  has_many :deliveries, class_name: "ActivityPubDelivery", dependent: :destroy, inverse_of: :activity_pub_follower

  scope :active, -> { where(revoked_at: nil) }

  def enqueue!(document)
    deliveries.create!(
      document: document, activity_type: document.fetch(:type), next_attempt_at: Time.current
    )
  end
end
