require "test_helper"

class ChatbotPublicoTest < ActionDispatch::IntegrationTest
  test "la guía solo responde dentro del frame del chatbot" do
    get "/como-se-juega"
    assert_response :not_found

    get chatbot_path(nodo: "tipos")
    assert_response :not_found

    get chatbot_path, headers: { "Turbo-Frame" => "otro_frame" }
    assert_response :not_found
  end

  test "un nodo recordado que ya no existe vuelve a la bienvenida dentro del frame" do
    load Rails.root.join("db/seeds/chatbot.rb")
    get chatbot_path(nodo: "eliminado"), headers: { "Turbo-Frame" => "chatbot_nodo" }

    assert_response :success
    assert_select "turbo-frame#chatbot_nodo [data-chatbot-clave=bienvenida]"
    assert_select "dialog", count: 0
  end

  test "si la guía todavía no está cargada el visitante recibe un mensaje" do
    get chatbot_path, headers: { "Turbo-Frame" => "chatbot_nodo" }

    assert_response :success
    assert_select "turbo-frame#chatbot_nodo p", "La guía todavía no está disponible."
  end

  test "un ejemplo deja de mostrarse si su enunciado pasa a ser jugable" do
    load Rails.root.join("db/seeds/chatbot.rb")
    Criptico.create!(id_fuente: "nueva-oculta", enunciado: "El mapa nuevo esconde un alimento",
                     respuesta: "PAN", enumeracion: "(3)", tipo: "oculta", dificultad: "facil",
                     definiciones: [ "un alimento" ], indicadores: [ "esconde" ], material: [ "mapa nuevo" ])
    get chatbot_path(nodo: "oculta"), headers: { "Turbo-Frame" => "chatbot_nodo" }

    assert_response :success
    assert_select "[data-chatbot-clave=oculta] p", text: /Leé el material de corrido/
    assert_no_match(/El mapa nuevo|se lee PAN/, response.body)
  end

  test "el historial filtra los ejemplos con el catálogo actual y solo carga opciones del último tema" do
    load Rails.root.join("db/seeds/chatbot.rb")
    Criptico.create!(id_fuente: "ejemplo-historial", enunciado: "El mapa nuevo esconde un alimento",
                     respuesta: "PAN", enumeracion: "(3)", tipo: "oculta", dificultad: "facil",
                     definiciones: [ "un alimento" ], indicadores: [ "esconde" ], material: [ "mapa nuevo" ])

    get chatbot_path(nodo: "bienvenida", historial: %w[oculta oculta tipos]),
        headers: { "Turbo-Frame" => "chatbot_nodo" }

    assert_response :success
    assert_select "template[data-chatbot-historico=oculta]", count: 1 do
      assert_select "p", text: /Leé el material de corrido/
      assert_select "blockquote", count: 0
    end
    assert_select "template[data-chatbot-historico=tipos] a", count: 0
    assert_select "turbo-frame a", text: "Los tipos de crípticos"
  end

  test "ofrece volver a los tipos desde un ejemplo y respeta un enlace configurado por el admin" do
    load Rails.root.join("db/seeds/chatbot.rb")
    ruta_tipos = chatbot_path(nodo: "tipos")
    ruta_ejemplo = chatbot_path(nodo: "anagrama")

    get ruta_ejemplo, headers: { "Turbo-Frame" => "chatbot_nodo" }
    assert_select "turbo-frame a[href=?]", ruta_tipos, text: "Ver otros tipos"

    ejemplo = NodoChatbot.find_by!(clave: "anagrama")
    tipos = NodoChatbot.find_by!(clave: "tipos")
    ejemplo.opciones.create!(texto: "Más operaciones", destino: tipos)

    get ruta_ejemplo, headers: { "Turbo-Frame" => "chatbot_nodo" }
    assert_select "turbo-frame a[href=?]", ruta_tipos, count: 1, text: "Más operaciones"
    assert_select "turbo-frame a", count: 0, text: "Ver otros tipos"
  end
end
