require "test_helper"

class MenuPublicoTest < ActionDispatch::IntegrationTest
  test "el layout público muestra el menú con el botón de la guía" do
    get root_path

    assert_response :success
    assert_select "nav[aria-label='Menú del sitio']" do
      assert_select "a.navbar-brand[href=?]", root_path
      assert_select "a.nav-link[href=?]", new_partida_path, "Jugar"
      assert_select "a.nav-link[href=?]", racha_path, "Mi racha"
      assert_select "a.nav-link[href=?]", tabla_de_posiciones_path, "Tabla de posiciones"
      assert_select "button.nav-link[data-action='chatbot#abrir'][aria-controls=panel_chatbot]", "Cómo se juega"
    end
  end

  test "el avatar flotante abre el mismo panel desde otra página pública" do
    get tabla_de_posiciones_path

    assert_select "body[data-chatbot-url-value=?]", chatbot_path
    assert_select "button.chatbot-lanzador[aria-label='Abrir chat de ayuda'][aria-controls=panel_chatbot][data-action='chatbot#abrir'] img"
    assert_select "a[href=?]", chatbot_path, count: 0
  end
end
