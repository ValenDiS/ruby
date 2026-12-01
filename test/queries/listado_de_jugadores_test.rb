require "test_helper"

class ListadoDeJugadoresTest < ActiveSupport::TestCase
  # Fixtures: Pedrito resolvió mate con 80 puntos y NombreFeo se rindió; los dos jugaron hoy.
  test "ordena por puntos y, si empatan, por nombre" do
    Jugador.create!(nombre: "Ana")

    filas = ListadoDeJugadores.new.call

    assert_equal [ "Pedrito", "Ana", "NombreFeo" ], filas.map { |fila| fila.jugador.nombre }
    assert_equal [ 80, 0, 0 ], filas.map(&:puntos)
  end

  test "usa el puntaje y la racha reales de cada jugador" do
    fila = ListadoDeJugadores.new.call.find { |f| f.jugador == jugadores(:pedrito) }

    assert_equal jugadores(:pedrito).puntos_totales, fila.puntos
    assert_equal jugadores(:pedrito).racha_actual, fila.racha
  end

  test "la cantidad de consultas no crece con la cantidad de jugadores" do
    antes = contar_consultas { ListadoDeJugadores.new.call }

    3.times do |i|
      jugador = Jugador.create!(nombre: "Extra #{i}")
      jugador.partidas.create!(criptico: cripticos(:mate), iniciado_at: 2.minutes.ago,
                               resuelto_at: 1.minute.ago, intentos: 1, puntos: 50)
    end

    assert_equal antes, contar_consultas { ListadoDeJugadores.new.call }
  end

  private
    def contar_consultas(&bloque)
      cantidad = 0
      contador = ->(*, datos) { cantidad += 1 unless datos[:name] == "SCHEMA" }
      ActiveSupport::Notifications.subscribed(contador, "sql.active_record", &bloque)
      cantidad
    end
end
