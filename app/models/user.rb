class User < ApplicationRecord
  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable

  normalizes :username, with: ->(value) { value.strip.downcase }
  validates :username, presence: true, uniqueness: true,
    format: { with: /\A[a-z0-9_]{1,30}\z/, message: "must use 1–30 letters, numbers, or underscores" }
  attr_readonly :username

  has_many :posts, inverse_of: :user
  has_many :activity_pub_followers, dependent: :destroy

  def activity_pub_key
    return OpenSSL::PKey::RSA.new(activity_pub_private_key) if activity_pub_private_key.present?

    with_lock do
      if activity_pub_private_key.blank?
        update!(activity_pub_private_key: OpenSSL::PKey::RSA.generate(2048).to_pem)
      end
    end
    OpenSSL::PKey::RSA.new(activity_pub_private_key)
  end
end
