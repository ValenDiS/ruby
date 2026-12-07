require "test_helper"

class AsignadorDelCripticoDelDiaTest < ActiveSupport::TestCase
  setup do
    @jugador = Jugador.create!(nombre: "Diaria")
    @del_dia = CripticoDelDia.new.criptico
  end

  def asignar
    AsignadorDelCripticoDelDia.call(jugador: @jugador)
  end

  test "crea una partida con el críptico del día" do
    resultado = nil
    assert_difference "Partida.count", 1 do
      resultado = asignar
    end

    assert resultado.exitoso?
    assert_equal :asignada, resultado.estado
    assert_equal @del_dia, resultado.partida.criptico
    assert_nil resultado.partida.iniciado_at
  end

  test "si ya la empezó, la retoma sin crear otra" do
    partida = @jugador.partidas.create!(criptico: @del_dia, iniciado_at: 1.minute.ago)

    assert_no_difference "Partida.count" do
      assert_equal :retomada, asignar.estado
    end
    assert_equal partida, asignar.partida
  end

  test "si ya la terminó, no le da otra" do
    @jugador.partidas.create!(criptico: @del_dia, iniciado_at: 2.minutes.ago, resuelto_at: 1.minute.ago, puntos: 210)

    resultado = asignar

    assert_equal :ya_jugado, resultado.estado
    assert_not resultado.exitoso?
  end

  test "si tiene otra partida abierta, primero tiene que terminarla" do
    otro = cripticos(:mate).dup
    otro.update!(id_fuente: "cr-otro", elegible_dia: false)
    abierta = @jugador.partidas.create!(criptico: otro)

    resultado = nil
    assert_no_difference "Partida.count" do
      resultado = asignar
    end
    assert_equal :otra_en_curso, resultado.estado
    assert_equal abierta, resultado.partida
  end

  test "sin críptico del día no asigna nada" do
    # El setup ya eligió (y guardó) el de hoy; para este caso no tiene que haber ninguno.
    EleccionDelDia.delete_all
    Criptico.update_all(elegible_dia: false)

    assert_equal :sin_criptico_del_dia, asignar.estado
  end

  test "un jugador bloqueado no puede jugarlo" do
    @jugador.update!(bloqueado: true)

    assert_equal :jugador_bloqueado, asignar.estado
  end

  test "si le había tocado ese críptico otro día, tampoco lo puede repetir" do
    @jugador.partidas.create!(criptico: @del_dia, iniciado_at: 3.days.ago, resuelto_at: 3.days.ago + 1.minute, puntos: 105)

    assert_equal :ya_jugado, asignar.estado
  end
end
