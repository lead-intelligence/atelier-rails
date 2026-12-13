Rails.application.routes.draw do
  mount Atelier::Engine => "/"

  resource :session, only: :new
  resources :passwords, param: :token, only: :edit
  root "pages#home"
end
