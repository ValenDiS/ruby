require "test_helper"

class JugadoresYPartidasTest < ActiveSupport::TestCase
  setup do
    travel_to Time.zone.local(2026, 12, 7, 12) # Lunes: la semana debe incluir las partidas de hoy.
    Partida.delete_all
    Jugador.delete_all

    %w[facil medio avanzado].each_with_index do |dificultad, indice|
      criptico = cripticos(:mate).dup
      criptico.update!(id_fuente: "demo-#{indice}", dificultad: dificultad)
    end
    Criptico.create!(
      id_fuente: "demo-mora", enunciado: "Amor loco da una fruta del bosque", enumeracion: "(4)",
      respuesta: "MORA", definiciones: [ "una fruta del bosque" ], indicadores: [ "loco" ],
      material: [ "amor" ], tipo: "anagrama", dificultad: "medio"
    )
  end

  test "carga historiales válidos con puntajes y rachas de distintas duraciones" do
    cargar_ejemplos

    assert_equal 5, Jugador.count
    assert_equal [ 18, 15, 2, 1 ], [ Partida.count, Partida.resueltas.count, Partida.rendidas.count, Partida.en_curso.count ]
    assert_equal %w[avanzado facil medio], Partida.joins(:criptico).distinct.pluck("cripticos.dificultad").sort
    assert_equal %w[anagrama oculta], Partida.joins(:criptico).distinct.pluck("cripticos.tipo").sort
    Partida.find_each do |partida|
      assert_predicate partida, :valid?
      assert_operator partida.iniciado_at, :<, Time.current
      fin = partida.resuelto_at || partida.rendido_at
      assert_operator fin, :<=, Time.current if fin
    end
    assert_equal 0, Partida.joins(:criptico).where(cripticos: { elegible_dia: true }).count
    assert Partida.rendidas.all? { |partida| partida.puntos.zero? }
    assert_nil Partida.en_curso.sole.puntos

    { "Demo Ana" => [ 5, 5 ], "Demo Bruno" => [ 3, 3 ], "Demo Carla" => [ 1, 1 ],
      "Demo Diego" => [ 1, 3 ], "Demo Elena" => [ 2, 2 ] }.each do |nombre, rachas|
      jugador = Jugador.find_by!(nombre: nombre)
      assert_equal rachas, [ jugador.racha_actual, jugador.mejor_racha ], nombre
    end

    ana = Jugador.find_by!(nombre: "Demo Ana")
    assert_equal [ 105, 220, 276, 120, 250 ], ana.partidas.order(:resuelto_at).pluck(:puntos)
  end

  test "las posiciones y las estadísticas muestran los ejemplos" do
    cargar_ejemplos

    { semana: 3, historico: 5, rachas: 5 }.each do |pestana, cantidad|
      assert_equal cantidad, TablaDePosiciones.new(pestana: pestana).call.top.size
    end
    assert_equal [ 5, 3, 2, 1, 1 ], TablaDePosiciones.new(pestana: :rachas).call.top.map(&:racha_actual)
    semanal = TablaDePosiciones.new(pestana: :semana).call.top.sum(&:resueltos)
    historico = TablaDePosiciones.new(pestana: :historico).call.top.sum(&:resueltos)
    assert_operator historico, :>, semanal

    Criptico::DIFICULTADES.each do |dificultad|
      %i[semana historico].each do |pestana|
        assert_not_empty TablaDePosiciones.new(pestana: pestana, dificultad: dificultad).call.top
      end
    end

    siete_dias = EstadisticasDeJuego.new(dias: 7).call
    treinta_dias = EstadisticasDeJuego.new(dias: 30).call
    assert_equal [ 15, 12, 2, 1 ], [ siete_dias.iniciadas, siete_dias.resueltas, siete_dias.rendidas, siete_dias.en_curso ]
    assert_equal [ 18, 15, 2, 1 ], [ treinta_dias.iniciadas, treinta_dias.resueltas, treinta_dias.rendidas, treinta_dias.en_curso ]
    assert_equal 5, treinta_dias.por_jugador.size
  end

  test "repetir la carga el mismo día y al día siguiente conserva todos los registros" do
    cargar_ejemplos
    jugadores = Jugador.order(:id).map(&:attributes)
    partidas = Partida.order(:id).map(&:attributes)

    cargar_ejemplos
    assert_equal jugadores, Jugador.order(:id).map(&:attributes)
    assert_equal partidas, Partida.order(:id).map(&:attributes)

    travel 1.day
    cargar_ejemplos
    assert_equal jugadores, Jugador.order(:id).map(&:attributes)
    assert_equal partidas, Partida.order(:id).map(&:attributes)
  end

  test "cerca de medianoche las resoluciones de hoy conservan su fecha" do
    travel_to Time.zone.local(2026, 12, 7, 0, 1)

    cargar_ejemplos

    assert_equal 3, Partida.resueltas.where(resuelto_at: Date.current.all_day).count
    assert_equal 3, TablaDePosiciones.new(pestana: :semana).call.top.size
    assert_equal 5, Jugador.find_by!(nombre: "Demo Ana").racha_actual
    assert_equal 3, Jugador.find_by!(nombre: "Demo Bruno").racha_actual
    assert Partida.all.all? { |partida| (partida.resuelto_at || partida.rendido_at || partida.iniciado_at) <= Time.current }
  end

  test "respeta nombres ocupados y conserva jugadores ajenos a los ejemplos" do
    jugador = Jugador.create!(nombre: "dEmO aNa", bloqueado: true)
    partida = jugador.partidas.create!(criptico: cripticos(:mate), iniciado_at: 1.minute.ago)
    otro = Jugador.create!(nombre: "Jugador existente")
    originales = [ jugador.attributes, partida.attributes, otro.attributes ]

    salida, = capture_io { load Rails.root.join("db/seeds/jugadores_y_partidas.rb") }

    assert_includes salida, "Demo Ana (el nombre ya existe)"
    assert_equal originales, [ jugador.reload.attributes, partida.reload.attributes, otro.reload.attributes ]
    assert_equal 6, Jugador.count
    assert_equal 14, Partida.count
  end

  test "un catálogo insuficiente no carga ejemplos ni altera datos existentes" do
    jugador = Jugador.create!(nombre: "Jugador existente")
    original = jugador.attributes
    Criptico.where.not(id: cripticos(:mate).id).update_all(activo: false)

    salida, = capture_io { load Rails.root.join("db/seeds/jugadores_y_partidas.rb") }

    assert_includes salida, "se necesitan al menos 5 crípticos"
    assert_equal 1, Jugador.count
    assert_equal original, jugador.reload.attributes
    assert_empty Partida.all
  end

  test "si falla la carga se revierte el conjunto completo" do
    MultiplicadorDificultad.where(dificultad: "avanzado").delete_all

    assert_raises(ActiveRecord::RecordNotFound) { cargar_ejemplos }

    assert_empty Jugador.all
    assert_empty Partida.all
  end

  private

  def cargar_ejemplos
    capture_io { load Rails.root.join("db/seeds/jugadores_y_partidas.rb") }
  end
end
