require "test_helper"

class MiRachaTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.zone.local(2026, 11, 20, 12, 0)
  end

  test "se llega desde el menú de cualquier página" do
    get tabla_de_posiciones_path

    assert_select "nav a.nav-link[href=?]", racha_path, text: "Mi racha"
  end

  test "sin nombre elegido pide registrarse" do
    get racha_path

    assert_redirected_to new_jugador_path
  end

  test "un jugador nuevo ve todo en cero y la invitación a empezar" do
    registrar_jugador

    get racha_path

    assert_response :success
    assert_select "#racha-actual", "0"
    assert_select "#mejor-racha", "0"
    assert_select "#puntos-totales", "0"
    assert_select ".alert", /empezar una racha/
  end

  test "muestra racha actual, mejor racha y puntos" do
    jugador = registrar_jugador
    [ 5.days.ago, 4.days.ago, 3.days.ago, 1.day.ago ].each_with_index do |dia, numero|
      criptico = cripticos(:mate).dup
      criptico.update!(id_fuente: "cr-mi-racha-#{numero}")
      jugador.partidas.create!(criptico: criptico, iniciado_at: dia - 1.minute, resuelto_at: dia, puntos: 50)
    end

    get racha_path

    assert_select "#racha-actual", "1"
    assert_select "#mejor-racha", "3"
    assert_select "#puntos-totales", "200"
    assert_select ".alert", /no jugaste hoy/
  end

  test "si ya jugó hoy lo felicita" do
    jugador = registrar_jugador
    jugador.partidas.create!(criptico: cripticos(:mate), iniciado_at: 2.minutes.ago,
                             resuelto_at: 1.minute.ago, puntos: 100)

    get racha_path

    assert_select "#racha-actual", "1"
    assert_select ".alert", /Ya jugaste hoy/
  end

  private
    def registrar_jugador
      post jugador_path, params: { jugador: { nombre: "Constante" } }
      Jugador.find_by!(nombre: "Constante")
    end
end
