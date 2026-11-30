require "test_helper"

class TablaDePosicionesTest < ActiveSupport::TestCase
  setup do
    travel_to Time.zone.local(2026, 11, 30, 12) # Lunes en Buenos Aires.
    Partida.delete_all
    @ana = jugadores(:pedrito)
    @beto = Jugador.create!(nombre: "Beto")
    @facil = cripticos(:mate)
    @avanzado = @facil.dup
    @avanzado.update!(id_fuente: "ranking-avanzado", dificultad: "avanzado")
  end

  test "suma puntos guardados y usa solo resoluciones para el promedio y el porcentaje sin pistas" do
    resolver(@ana, puntos: 75, segundos: 40)
    resolver(@ana, criptico: @avanzado, puntos: 25, segundos: 80, pistas: 3)
    rendir(@beto, Time.current)
    @beto.partidas.create!(criptico: @avanzado, iniciado_at: 1.minute.ago)

    resultado = tabla(jugador_actual: @ana)
    assert_equal [ @ana.id ], resultado.top.map(&:jugador_id)
    fila = resultado.fila_jugador
    assert_equal resultado.top.first, fila
    assert_equal [ 1, @ana.nombre, 100, 2, 60.0, 50.0, 1, 1 ],
      [ fila.posicion, fila.nombre, fila.puntos, fila.resueltos, fila.tiempo_promedio,
        fila.porcentaje_sin_pistas, fila.racha_actual, fila.mejor_racha ]
  end

  test "desempata por menor promedio antes de redondear y por id si también coincide el tiempo" do
    caro = Jugador.create!(nombre: "Caro")
    resolver(@ana, puntos: 50, segundos: 30.4)
    resolver(@beto, puntos: 25, segundos: 20.2)
    resolver(@beto, criptico: @avanzado, puntos: 25, segundos: 40.2)
    resolver(caro, puntos: 50, segundos: 30.2, fin: 2.hours.ago)

    assert_equal [ @beto.id, caro.id, @ana.id ], tabla.top.map(&:jugador_id)
  end

  test "la semana empieza el lunes a medianoche de Argentina y cuenta la fecha de resolución" do
    lunes = Time.current.beginning_of_week
    resolver(@ana, puntos: 90, fin: lunes - 1.second)
    resolver(@beto, puntos: 40, fin: lunes)

    assert_equal [ @beto.id ], tabla.top.map(&:jugador_id)
    assert_equal [ @ana.id, @beto.id ], tabla(:historico).top.map(&:jugador_id)
  end

  test "el reinicio corta ambos rankings de puntos y conserva el historial y las rachas" do
    resolver(@ana, puntos: 130, fin: 1.day.ago)
    reinicio = 1.hour.ago
    resolver(@beto, puntos: 90, fin: reinicio)
    configuraciones(:actual).update!(tabla_reiniciada_at: reinicio)
    resolver(@ana, criptico: @avanzado, puntos: 10, fin: reinicio + 1.second)

    %i[semana historico].each do |pestana|
      filas = tabla(pestana).top
      assert_equal [ @ana.id ], filas.map(&:jugador_id)
      assert_equal [ 10, 1, 2, 2 ], filas.first.to_h.values_at(:puntos, :resueltos, :racha_actual, :mejor_racha)
    end
    assert_equal 140, @ana.puntos_totales
  end

  test "la dificultad filtra puntos y estadísticas en ambas pestañas aunque el críptico se desactive" do
    resolver(@ana, puntos: 90)
    resolver(@ana, criptico: @avanzado, puntos: 20, segundos: 82, pistas: 1)
    resolver(@beto, puntos: 40)
    @avanzado.update!(activo: false, en_fuente: false)

    %i[semana historico].each do |pestana|
      resultado = tabla(pestana, dificultad: "avanzado", jugador_actual: @beto)
      assert_equal [ @ana.id ], resultado.top.map(&:jugador_id)
      assert_equal [ 20, 1, 82, 0.0 ], resultado.top.first.to_h.values_at(:puntos, :resueltos, :tiempo_promedio, :porcentaje_sin_pistas)
      assert_nil resultado.fila_jugador
    end
  end

  test "ordena rachas activas incluyendo rendiciones, con el récord de toda la historia" do
    hace = ->(dias) { Time.current.ago(dias.days).change(hour: 23, min: 30) }
    [ 10, 9, 8 ].each { |dias| rendir(@ana, hace.call(dias), otro_criptico("dia-#{dias}")) }
    rendir(@ana, hace.call(2))
    rendir(@ana, hace.call(1), @avanzado)
    resolver(@beto, puntos: 90)
    caro = Jugador.create!(nombre: "Caro")
    resolver(caro, puntos: 100, fin: hace.call(2))
    configuraciones(:actual).update!(tabla_reiniciada_at: 1.hour.ago)

    resultado = tabla(:rachas, dificultad: "avanzado", jugador_actual: caro)
    assert_equal [ @ana.id, @beto.id ], resultado.top.map(&:jugador_id)
    assert_equal [ 2, 3, 0, 0, nil, nil ], resultado.top.first.to_h.values_at(
      :racha_actual, :mejor_racha, :puntos, :resueltos, :tiempo_promedio, :porcentaje_sin_pistas
    )
    assert_equal [ 1, 90 ], resultado.top.last.to_h.values_at(:racha_actual, :puntos)
    assert_nil resultado.fila_jugador
  end

  test "un jugador bloqueado queda fuera en todas las pestañas" do
    resolver(@ana, puntos: 100)
    resolver(@beto, puntos: 10)
    @ana.update!(bloqueado: true)

    %i[semana historico rachas].each do |pestana|
      resultado = tabla(pestana, jugador_actual: @ana)
      assert_equal [ [ @beto.id, 1 ] ], resultado.top.map { |fila| [ fila.jugador_id, fila.posicion ] }
      assert_nil resultado.fila_jugador
    end
  end

  test "entrega el top 20 y el puesto real al pie con un número fijo de consultas" do
    21.times do |i|
      resolver(Jugador.create!(nombre: "Jugador #{i}"), puntos: 100 - i)
    end
    ultimo = Jugador.create!(nombre: "Último")
    resolver(ultimo, puntos: 1)

    ActiveRecord::Base.uncached do
      %i[semana historico rachas].each do |pestana|
        assert_queries_count(4) do
          resultado = tabla(pestana, jugador_actual: ultimo)
          assert_equal (1..20).to_a, resultado.top.map(&:posicion)
          assert_not_includes resultado.top.map(&:jugador_id), ultimo.id
          assert_equal [ ultimo.id, 22 ], resultado.fila_jugador.to_h.values_at(:jugador_id, :posicion)
        end
      end
    end
  end

  test "una visita sin identidad puede consultar incluso una tabla vacía" do
    %i[semana historico rachas].each do |pestana|
      resultado = tabla(pestana)
      assert_empty resultado.top
      assert_nil resultado.fila_jugador
    end
  end

  private

  def tabla(pestana = :semana, **opciones)
    TablaDePosiciones.new(pestana:, **opciones).call
  end

  def resolver(jugador, puntos:, criptico: @facil, fin: Time.current, segundos: 30, pistas: 0)
    jugador.partidas.create!(criptico:, puntos:, pistas_usadas: pistas, iniciado_at: fin - segundos, resuelto_at: fin)
  end

  def rendir(jugador, fin, criptico = @facil)
    jugador.partidas.create!(criptico:, puntos: 0, iniciado_at: fin - 1.minute, rendido_at: fin)
  end

  def otro_criptico(clave)
    criptico = @facil.dup
    criptico.update!(id_fuente: clave)
    criptico
  end
end
