Atelier::Engine.routes.draw do
  get "atelier/enter", to: "entries#show", constraints: ->(_request) { ENV["ATELIER_ENTER_KEY"].present? }
  get "error_feed", to: "error_feeds#show"
  get "business_feed", to: "business_feeds#show"
end
