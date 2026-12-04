require "test_helper"

class Admin::DashboardControllerTest < ActionDispatch::IntegrationTest
  test "sin login redirige al login" do
    get admin_root_path
    assert_redirected_to new_session_path
  end

  test "el admin ve el resumen y los accesos a todas las secciones" do
    sign_in_as(users(:admin))

    get admin_root_path

    assert_response :success
    assert_select "main a[href=?]", admin_cripticos_path
    assert_select "main a[href=?]", admin_jugadores_path
    assert_select "main a[href=?]", admin_sincronizaciones_path
    assert_select "main a[href=?]", admin_puntajes_por_tipo_path
    assert_select ".card", text: /Críptico del día: cr-dia-01/
  end

  test "el editor de puntajes solo ve el acceso a puntajes" do
    sign_in_as(users(:editor))

    get admin_root_path

    assert_response :success
    assert_select "main a[href=?]", admin_puntajes_por_tipo_path
    assert_select "main a[href=?]", admin_cripticos_path, count: 0
    assert_select "main a[href=?]", admin_jugadores_path, count: 0
  end
end
