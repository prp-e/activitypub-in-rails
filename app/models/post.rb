class Post < ApplicationRecord
  MAX_LENGTH = 500

  belongs_to :user
  validates :body, presence: true, length: { maximum: MAX_LENGTH }
  attribute :public_id, default: -> { SecureRandom.uuid }
  attr_readonly :public_id

  scope :recent, -> { order(created_at: :desc, id: :desc) }

  def to_param
    public_id
  end
end
