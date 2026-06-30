Rails.application.routes.draw do
  # Lesson 7: a form posts the collection ID to a single StaticPagesController
  # action that loads + renders the gallery.
  get  "collections/:collection_id", to: "static_pages#show",
       as: :collection, constraints: { collection_id: %r{[^/]+} }
  post "collections",                to: "static_pages#show",
       as: :collections

  root "static_pages#home"
end
