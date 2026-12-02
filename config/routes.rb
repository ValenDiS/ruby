Rails.application.routes.draw do
  root "inicio#show"
  get "como-se-juega", to: "chatbot#show", as: :chatbot

  scope module: :publico do
    resource :jugador, only: %i[ new create edit update ]
    resource :cambio_de_jugador, only: %i[ new create ], controller: "cambios_de_jugador"
    resource :racha, only: :show, path: "mi-racha"
    resource :criptico_del_dia, only: %i[ show create ], path: "criptico-del-dia", controller: "cripticos_del_dia"
    get "tabla-de-posiciones", to: "posiciones#index", as: :tabla_de_posiciones
    resources :partidas, only: %i[ new create show ] do
      post :iniciar, on: :member
      post :responder, on: :member
      post :pedir_pista, on: :member
      post :rendirse, on: :member
    end
  end

  resource :session, only: %i[ new create destroy ]

  namespace :admin do
    root "dashboard#show"
    get "estadisticas", to: "estadisticas#show", as: :estadisticas
    resources :nodos_chatbot, except: :show
    resources :users, only: %i[ index new create edit update ]
    resources :puntajes_por_tipo, only: %i[ index update ]
    resources :multiplicadores_dificultad, only: :update
    resource :configuracion, only: %i[ edit update ]
    resources :cripticos, only: %i[ index update ]
    resources :sincronizaciones, only: %i[ index show create ]
    resources :jugadores, only: %i[ index update ] do
      post :reiniciar_tabla, on: :collection
    end
  end

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
end
