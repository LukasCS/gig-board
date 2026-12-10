module ApplicationHelper
  # Chilean pesos are written with dots between thousands and no decimals: $150.000
  def clp(amount)
    amount.to_i.zero? ? "To agree" : number_to_currency(amount, unit: "$", delimiter: ".", precision: 0, format: "%u%n")
  end

  def city_options(selected = nil, include_blank: "Any city")
    options_for_select(NorthernChile::CITIES, selected).then do |opts|
      include_blank ? content_tag(:option, include_blank, value: "") + opts : opts
    end
  end

  def status_badge(booking)
    tag.span(booking.status.capitalize, class: "badge badge-#{booking.status}")
  end
end
