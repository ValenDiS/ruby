require "test_helper"

class AdminChatbotTest < ActionDispatch::IntegrationTest
  setup do
    @menu = NodoChatbot.create!(clave: "bienvenida", mensaje: "Elegí un tema")
    @pistas = NodoChatbot.create!(clave: "pistas", mensaje: "Cómo usar las pistas")
  end

  test "el admin publica un tema, cambia el destino de un botón y puede quitarlo antes de borrar el tema" do
    sign_in_as(users(:admin))
    get admin_root_path
    assert_select "nav a[href=?]", admin_nodos_chatbot_path, text: "Chatbot"
    get new_admin_nodo_chatbot_path
    assert_select "form[action=?]", admin_nodos_chatbot_path

    post admin_nodos_chatbot_path, params: { nodo_chatbot: { clave: "reglas", mensaje: "Reglas del juego" } }
    tema = NodoChatbot.find_by!(clave: "reglas")
    assert_redirected_to edit_admin_nodo_chatbot_path(tema)
    follow_redirect!
    assert_select "textarea[name='nodo_chatbot[mensaje]']", text: "Reglas del juego"
    assert_select "select[name='nodo_chatbot[opciones_attributes][0][destino_id]'] option[value=?]", @pistas.id.to_s

    patch admin_nodo_chatbot_path(@menu), params: { nodo_chatbot: {
      opciones_attributes: { "0" => { texto: "Ver pistas", destino_id: @pistas.id } }
    } }
    boton = @menu.opciones.find_by!(destino: @pistas)
    patch admin_nodo_chatbot_path(@menu), params: { nodo_chatbot: {
      mensaje: "¿Por dónde empezamos?",
      opciones_attributes: { "0" => { id: boton.id, texto: "Leer las reglas", destino_id: tema.id } }
    } }
    assert_redirected_to edit_admin_nodo_chatbot_path(@menu)
    sign_out
    get chatbot_path, headers: { "Turbo-Frame" => "chatbot_nodo" }
    assert_response :success
    assert_select "template[data-chatbot-clave=bienvenida] p", "¿Por dónde empezamos?"
    assert_select "turbo-frame a[href=?]", chatbot_path(nodo: "reglas"), text: "Leer las reglas"
    get chatbot_path(nodo: "reglas"), headers: { "Turbo-Frame" => "chatbot_nodo" }
    assert_select "turbo-frame a", text: "Volver al menú", count: 1

    sign_in_as(users(:admin))
    assert_no_difference("NodoChatbot.count") { delete admin_nodo_chatbot_path(tema) }
    assert_redirected_to edit_admin_nodo_chatbot_path(tema)
    patch admin_nodo_chatbot_path(@menu), params: { nodo_chatbot: {
      opciones_attributes: { "0" => { id: boton.id, _destroy: "1" } }
    } }
    assert_not OpcionChatbot.exists?(boton.id)
    assert_difference("NodoChatbot.count", -1) { delete admin_nodo_chatbot_path(tema) }
    assert_redirected_to admin_nodos_chatbot_path
  end

  test "la bienvenida conserva su clave y no se borra aunque no tenga enlaces entrantes" do
    sign_in_as(users(:admin))
    patch admin_nodo_chatbot_path(@menu), params: { nodo_chatbot: { clave: "otro" } }
    assert_response :unprocessable_entity
    assert_equal "bienvenida", @menu.reload.clave
    assert_no_difference("NodoChatbot.count") { delete admin_nodo_chatbot_path(@menu) }
    assert_redirected_to edit_admin_nodo_chatbot_path(@menu)
  end

  test "los errores de un botón o de un ejemplo conservan el tema publicado" do
    sign_in_as(users(:admin))
    patch admin_nodo_chatbot_path(@menu), params: { nodo_chatbot: {
      mensaje: "Cambio incompleto", opciones_attributes: { "0" => { texto: "Sin destino" } }
    } }
    assert_response :unprocessable_entity
    assert_equal "Elegí un tema", @menu.reload.mensaje
    assert_empty @menu.opciones

    patch admin_nodo_chatbot_path(@menu), params: { nodo_chatbot: { ejemplo: cripticos(:mate).enunciado } }
    assert_response :unprocessable_entity
    assert_nil @menu.reload.ejemplo
  end

  test "el editor no ve el enlace ni puede acceder por URL o modificar el recorrido" do
    sign_in_as(users(:editor))
    get admin_root_path
    assert_select "nav a[href=?]", admin_nodos_chatbot_path, count: 0
    get admin_nodos_chatbot_path
    assert_redirected_to admin_root_path
    get edit_admin_nodo_chatbot_path(@menu)
    assert_redirected_to admin_root_path
    post admin_nodos_chatbot_path, params: { nodo_chatbot: { clave: "nuevo", mensaje: "Hola" } }
    assert_redirected_to admin_root_path
    patch admin_nodo_chatbot_path(@menu), params: { nodo_chatbot: {
      mensaje: "Otro", opciones_attributes: { "0" => { texto: "Nuevo botón", destino_id: @pistas.id } }
    } }
    assert_redirected_to admin_root_path
    delete admin_nodo_chatbot_path(@pistas)
    assert_redirected_to admin_root_path
    assert_equal 2, NodoChatbot.count
    assert_equal "Elegí un tema", @menu.reload.mensaje
    assert_empty @menu.opciones
  end

  test "dos botones nuevos al mismo destino no se publican parcialmente" do
    sign_in_as(users(:admin))
    patch admin_nodo_chatbot_path(@menu), params: { nodo_chatbot: {
      mensaje: "Menú con duplicados", opciones_attributes: {
        "0" => { texto: "Pista uno", destino_id: @pistas.id },
        "1" => { texto: "Pista dos", destino_id: @pistas.id }
      }
    } }
    assert_response :unprocessable_entity
    assert_empty @menu.reload.opciones
    assert_equal "Elegí un tema", @menu.mensaje
  end

  test "el visitante puede leer la guía pero requiere login para administrarla" do
    get chatbot_path, headers: { "Turbo-Frame" => "chatbot_nodo" }
    assert_response :success
    get admin_nodos_chatbot_path
    assert_redirected_to new_session_path
  end
end
