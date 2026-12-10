class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_one :band, dependent: :destroy
  has_one :venue, dependent: :destroy

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  validates :email_address, presence: true, uniqueness: true,
                            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true

  # The band or venue this account runs (each account has exactly one).
  def profile
    band || venue
  end
end
