require "test_helper"

class JugarCripticoDelDiaTest < ActionDispatch::IntegrationTest
  setup do
    @del_dia = CripticoDelDia.new.criptico
  end

  test "se llega desde el menú y muestra la dificultad sin el enunciado ni el tipo" do
    get root_path
    assert_select "nav a.nav-link[href=?]", criptico_del_dia_path, text: "Críptico del día"

    get criptico_del_dia_path

    assert_response :success
    assert_select "#dificultad-del-dia", "Fácil"
    assert_not_includes response.body, @del_dia.enunciado
    assert_not_includes response.body, @del_dia.respuesta
    # El tipo es la primera pista: mostrarlo antes de jugar sería regalarla.
    assert_not_includes response.body, I18n.t("cripticos.tipos.#{@del_dia.tipo}")
  end

  test "para jugarlo hay que elegir nombre" do
    post criptico_del_dia_path

    assert_redirected_to new_jugador_path
  end

  test "jugarlo crea la partida con el críptico del día y lleva a la pantalla de juego" do
    jugador = registrar_jugador

    assert_difference "Partida.count", 1 do
      post criptico_del_dia_path
    end

    partida = jugador.partidas.last
    assert_equal @del_dia, partida.criptico
    assert_redirected_to partida_path(partida)
  end

  test "si ya lo jugó lo avisa y no ofrece jugarlo de nuevo" do
    jugador = registrar_jugador
    jugador.partidas.create!(criptico: @del_dia, iniciado_at: 2.minutes.ago, resuelto_at: 1.minute.ago, puntos: 210)

    get criptico_del_dia_path

    assert_select ".alert", /Ya jugaste este críptico y sumaste 210 puntos/
    assert_select "button", text: "Jugar el críptico del día", count: 0
  end

  test "si tiene otra partida abierta le pide terminarla" do
    jugador = registrar_jugador
    otro = cripticos(:mate).dup
    otro.update!(id_fuente: "cr-otro-abierto", elegible_dia: false)
    jugador.partidas.create!(criptico: otro)

    post criptico_del_dia_path
    follow_redirect!

    assert_select ".alert", /Tenés otra partida sin terminar/
  end

  private
    def registrar_jugador
      post jugador_path, params: { jugador: { nombre: "Diaria" } }
      Jugador.find_by!(nombre: "Diaria")
    end
end
