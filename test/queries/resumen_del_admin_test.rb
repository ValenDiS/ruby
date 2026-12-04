require "test_helper"

class ResumenDelAdminTest < ActiveSupport::TestCase
  # Fixtures: 2 crípticos jugables (mate y toro, reservado para el día), 2 jugadores (1 bloqueado),
  # 1 partida resuelta hoy.
  setup { @resumen = ResumenDelAdmin.new }

  test "cuenta crípticos, jugadores y partidas de hoy" do
    assert_equal 2, @resumen.cripticos_jugables
    assert_equal 1, @resumen.cripticos_elegibles_del_dia
    assert_equal 2, @resumen.jugadores
    assert_equal 1, @resumen.jugadores_bloqueados
    assert_equal 1, @resumen.partidas_resueltas_hoy
  end

  test "las partidas resueltas otro día no cuentan como de hoy" do
    travel 1.day do
      assert_equal 0, @resumen.partidas_resueltas_hoy
    end
  end

  test "devuelve el críptico del día y la última sincronización" do
    assert_equal cripticos(:toro), @resumen.criptico_de_hoy
    assert_nil @resumen.ultima_sincronizacion

    sincronizacion = Sincronizacion.create!(url: "https://ejemplo.test/v1/cryptics.json", estado: "sin_cambios", version: "1")
    assert_equal sincronizacion, @resumen.ultima_sincronizacion
  end
end
