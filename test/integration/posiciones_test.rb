require "test_helper"

class PosicionesTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.zone.local(2026, 11, 30, 12)
    @mate = cripticos(:mate)
    partidas(:resuelta).update!(iniciado_at: 2.minutes.ago, resuelto_at: 1.minute.ago)
  end

  test "un visitante ve las tres pestañas y los resultados de la semana" do
    get tabla_de_posiciones_path

    assert_response :success
    assert_select "main h1", "Tabla de posiciones"
    assert_select "main .nav-tabs a", count: 3
    assert_select "main a[aria-current='page']", "Esta semana"
    assert_select "table tbody tr", count: 1 do
      assert_select "th[scope='row']", "Pedrito"
      assert_select "td", count: 7
      assert_select "td", "80"
      assert_select "td", "60 s"
      assert_select "td", "0 %"
      assert_select "td .badge", "1 día"
    end
    assert_select "table tr.table-primary, table tfoot", count: 0
  end

  test "la dificultad se conserva al cambiar entre pestañas de puntos" do
    avanzado = @mate.dup
    avanzado.update!(id_fuente: "avanzado-posiciones", dificultad: "avanzado")
    resolver(registrar_jugador, puntos: 120, criptico: avanzado, fin: 1.day.ago)

    get tabla_de_posiciones_path(pestana: "historico", dificultad: "avanzado")

    assert_response :success
    assert_select "main a[aria-current='page']", "Histórico"
    assert_select "main a[href=?]", tabla_de_posiciones_path(pestana: "semana", dificultad: "avanzado"), "Esta semana"
    assert_select "main a[href=?]", tabla_de_posiciones_path(pestana: "rachas"), "Mejores rachas"
    assert_select "form input[name='pestana'][value='historico']"
    assert_select "select[name='dificultad'] option[selected][value='avanzado']", "Avanzado"
    assert_select "tbody tr.table-primary", count: 1 do
      assert_select "th[scope='row'] .badge", "Vos"
      assert_select "td", "120"
    end
    assert_select "tbody tr", count: 1
    assert_select "tfoot", count: 0

    get tabla_de_posiciones_path(pestana: "semana", dificultad: "avanzado")

    assert_select "main", /No hay crípticos resueltos para esta selección/
    assert_select "table", count: 0
  end

  test "mejores rachas oculta el filtro y muestra una rendición con su récord" do
    jugador = registrar_jugador
    jugador.partidas.create!(criptico: @mate, iniciado_at: 2.minutes.ago, rendido_at: 1.minute.ago, puntos: 0)

    get tabla_de_posiciones_path(pestana: "rachas", dificultad: "avanzado")

    assert_response :success
    assert_select "main a[aria-current='page']", "Mejores rachas"
    assert_select "main select[name='dificultad']", count: 0
    assert_select "tbody tr.table-primary", count: 1 do
      assert_select "td", text: "—", count: 2
      assert_select "td:last-child .badge", "1 día"
    end
  end

  test "muestra al pie la posición real y excluye al jugador bloqueado" do
    20.times do |indice|
      resolver(Jugador.create!(nombre: "Jugador #{indice}"), puntos: 100 - indice)
    end
    jugador = registrar_jugador
    resolver(jugador, puntos: 1)
    partidas(:rendida).update!(rendido_at: nil, iniciado_at: 2.minutes.ago, resuelto_at: 1.minute.ago, puntos: 300)

    get tabla_de_posiciones_path

    assert_select "tbody tr", count: 20
    assert_select "tbody .table-primary", count: 0
    assert_select "tfoot tr.table-primary", count: 1 do
      assert_select "td:first-child", "22"
      assert_select "th .badge", "Vos"
    end
    assert_select "table", text: /NombreFeo/, count: 0
  end

  test "una URL con parámetros desconocidos vuelve a la semana sin filtro" do
    get tabla_de_posiciones_path, params: { pestana: [ "historico" ], dificultad: { valor: "medio" } }

    assert_response :success
    assert_select "main a[aria-current='page']", "Esta semana"
    assert_select "tbody th", "Pedrito"
  end

  private

  def registrar_jugador
    post jugador_path, params: { jugador: { nombre: "Mica" } }
    Jugador.find_by!(nombre: "Mica")
  end

  def resolver(jugador, puntos:, criptico: @mate, fin: 1.minute.ago)
    jugador.partidas.create!(criptico:, puntos:, iniciado_at: fin - 1.minute, resuelto_at: fin)
  end
end
