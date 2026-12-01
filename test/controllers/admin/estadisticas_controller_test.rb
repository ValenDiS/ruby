require "test_helper"

class Admin::EstadisticasControllerTest < ActionDispatch::IntegrationTest
  test "pide login para acceder por URL" do
    get admin_estadisticas_path

    assert_redirected_to new_session_path
  end

  test "el editor no ve el enlace y recibe el rechazo al entrar por URL" do
    sign_in_as(users(:editor))

    get admin_estadisticas_path

    assert_redirected_to admin_root_path
    follow_redirect!
    assert_select "nav a[href=?]", admin_estadisticas_path, count: 0
  end

  test "el administrador puede cambiar el período y ver los conteos y gráficos" do
    travel_to Time.zone.local(2026, 11, 30, 12)
    partidas(:resuelta).update!(iniciado_at: 8.days.ago, resuelto_at: 8.days.ago + 1.minute)
    partidas(:rendida).update!(iniciado_at: 8.days.ago, rendido_at: 8.days.ago + 2.minutes)
    sign_in_as(users(:admin))

    get admin_estadisticas_path

    assert_response :success
    assert_select "nav a[href=?]", admin_estadisticas_path, "Estadísticas"
    assert_select "option[selected][value='30']", "Últimos 30 días"
    assert_select "section[aria-labelledby='tipo-de-criptico'] li", /Oculta/ do
      assert_select "meter[value='2'][max='2']"
    end
    assert_select "tbody tr", text: /Pedrito/ do
      assert_select "td", "1"
      assert_select "meter[value='100.0'][max='100']"
    end

    get admin_estadisticas_path(dias: "7")

    assert_response :success
    assert_select "option[selected][value='7']", "Últimos 7 días"
    assert_select "main p", "No hay partidas iniciadas en este período."
    assert_select "meter", count: 0
  end

  test "un período no reconocido usa el valor por defecto" do
    sign_in_as(users(:admin))

    get admin_estadisticas_path, params: { dias: [ "7" ] }

    assert_response :success
    assert_select "option[selected][value='30']", "Últimos 30 días"
  end
end
