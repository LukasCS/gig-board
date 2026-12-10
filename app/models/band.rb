class Band < ApplicationRecord
  belongs_to :user
  has_many :bookings, dependent: :destroy

  validates :name, presence: true, length: { maximum: 80 }
  validates :city, inclusion: { in: NorthernChile::CITIES }
  validates :genre, inclusion: { in: NorthernChile::GENRES }
  validates :members, numericality: { only_integer: true, in: 1..30 }
  validates :bio, length: { maximum: 2000 }
  validate :user_has_no_venue

  scope :in_city, ->(city) { city.present? ? where(city: city) : all }
  scope :of_genre, ->(genre) { genre.present? ? where(genre: genre) : all }

  def confirmed_gigs
    bookings.accepted.includes(slot: :venue).order(:date)
  end

  private

  def user_has_no_venue
    errors.add(:user, "already runs a venue") if user&.venue.present?
  end
end
