class User < ApplicationRecord
  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable

  normalizes :username, with: ->(value) { value.strip.downcase }
  validates :username, presence: true, uniqueness: true,
    format: { with: /\A[a-z0-9_]{1,30}\z/, message: "must use 1–30 letters, numbers, or underscores" }
  attr_readonly :username

  has_many :posts, inverse_of: :user
end
