class Post < ApplicationRecord
  MAX_LENGTH = 500

  belongs_to :user
  validates :body, presence: true, length: { maximum: MAX_LENGTH }
  attribute :public_id, default: -> { SecureRandom.uuid }
  attr_readonly :public_id

  scope :recent, -> { order(created_at: :desc, id: :desc) }

  after_create :enqueue_federation

  def to_param
    public_id
  end

  private

  def enqueue_federation
    user.with_lock do
      document = ActivityPub::Documents.create(self)
      user.activity_pub_followers.active.find_each { |follower| follower.enqueue!(document) }
    end
  end
end
