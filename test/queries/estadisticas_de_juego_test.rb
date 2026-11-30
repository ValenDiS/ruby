require "test_helper"

class EstadisticasDeJuegoTest < ActiveSupport::TestCase
  setup do
    travel_to Time.zone.local(2026, 11, 30, 12)
    Partida.delete_all
    @mate = cripticos(:mate)
    @mora = Criptico.create!(
      id_fuente: "estadisticas-mora", enunciado: "Amor loco da una fruta del bosque", enumeracion: "(4)",
      respuesta: "MORA", definiciones: [ "una fruta del bosque" ], indicadores: [ "loco" ],
      material: [ "amor" ], tipo: "anagrama", dificultad: "facil"
    )
  end

  test "agrupa por tipo y jugador e incluye rendidas y en curso en el total iniciado" do
    pedrito = jugadores(:pedrito)
    beto = Jugador.create!(nombre: "Beto")
    pedrito.partidas.create!(criptico: @mate, iniciado_at: 5.minutes.ago, resuelto_at: 3.minutes.ago)
    pedrito.partidas.create!(criptico: @mora, iniciado_at: 5.minutes.ago, rendido_at: 2.minutes.ago)
    beto.partidas.create!(criptico: @mate, iniciado_at: 5.minutes.ago)
    beto.partidas.create!(criptico: @mora)
    @mate.update!(activo: false)

    assert_queries_count(2) do
      resultado = EstadisticasDeJuego.new(dias: 7).call
      assert_equal [ [ "oculta", 2 ], [ "anagrama", 1 ] ], resultado.por_tipo
      assert_equal [ 3, 1, 1, 1 ], [ resultado.iniciadas, resultado.resueltas, resultado.rendidas, resultado.en_curso ]
      assert_equal [ [ "Beto", 1, 0.0 ], [ "Pedrito", 2, 50.0 ] ],
        resultado.por_jugador.map { |fila| [ fila.nombre, fila.iniciadas, fila.porcentaje_resuelto ] }
    end
  end

  test "el período incluye hoy y empieza a medianoche en Argentina" do
    desde = Time.zone.local(2026, 11, 24)
    pedrito = jugadores(:pedrito)
    pedrito.partidas.create!(criptico: @mate, iniciado_at: desde - 1.second, resuelto_at: desde + 1.minute)
    pedrito.partidas.create!(criptico: @mora, iniciado_at: desde)

    assert_equal [ [ "anagrama", 1 ] ], EstadisticasDeJuego.new(dias: 7).call.por_tipo
    assert_equal 2, EstadisticasDeJuego.new(dias: 30).call.iniciadas
  end
end
