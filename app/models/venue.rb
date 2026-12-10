class Venue < ApplicationRecord
  belongs_to :user
  has_many :slots, dependent: :destroy
  has_many :bookings, through: :slots

  validates :name, presence: true, length: { maximum: 80 }
  validates :city, inclusion: { in: NorthernChile::CITIES }
  validates :capacity, numericality: { only_integer: true, in: 1..100_000 }
  validates :bio, length: { maximum: 2000 }
  validate :user_has_no_band

  scope :in_city, ->(city) { city.present? ? where(city: city) : all }

  def open_slots
    slots.open.upcoming.order(:date)
  end

  private

  def user_has_no_band
    errors.add(:user, "already runs a band") if user&.band.present?
  end
end
