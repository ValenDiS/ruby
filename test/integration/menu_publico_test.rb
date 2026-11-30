require "test_helper"

class MenuPublicoTest < ActionDispatch::IntegrationTest
  test "el layout público muestra el menú con las cuatro secciones" do
    get root_path

    assert_response :success
    assert_select "nav[aria-label='Menú del sitio']" do
      assert_select "a.navbar-brand[href=?]", root_path
      assert_select "a.nav-link[href=?]", new_partida_path, "Jugar"
      assert_select "a.nav-link[href=?]", racha_path, "Mi racha"
      assert_select "a.nav-link[href=?]", tabla_de_posiciones_path, "Tabla de posiciones"
      assert_select "a.nav-link[href=?]", chatbot_path, "Cómo se juega"
    end
  end
end
