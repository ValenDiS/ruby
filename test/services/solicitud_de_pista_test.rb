require "test_helper"

class SolicitudDePistaTest < ActiveSupport::TestCase
  setup do
    @jugador = Jugador.create!(nombre: "Curiosa")
    @partida = @jugador.partidas.create!(criptico: cripticos(:mate), iniciado_at: 2.minutes.ago, intentos: 2)
  end

  test "revela cuatro pistas sin alterar intentos, tiempo ni puntos" do
    originales = @partida.attributes.except("pistas_usadas", "updated_at")

    4.times do |previas|
      assert_equal :pista_revelada, pedir(previas: previas).estado
      assert_equal previas + 1, @partida.reload.pistas_usadas
      assert_equal originales, @partida.attributes.except("pistas_usadas", "updated_at")
    end

    assert_equal :sin_pistas, pedir.estado
    assert_equal 4, @partida.reload.pistas_usadas
  end

  test "dos pedidos preparados desde el mismo estado consumen una sola pista" do
    otra_pestana = SolicitudDePista.new(jugador: Jugador.find(@jugador.id),
                                       partida: Partida.find(@partida.id), pistas_previas: 0)
    pedir

    assert_equal :pistas_desactualizadas, otra_pestana.call.estado
    assert_equal 1, @partida.reload.pistas_usadas
    assert_equal :pista_revelada, pedir.estado
    assert_equal 2, @partida.reload.pistas_usadas
  end

  test "el contador debe ser un entero igual al estado guardado" do
    [ nil, "0", -1, 1, 4, [], {} ].each do |previas|
      assert_equal :pistas_desactualizadas, pedir(previas: previas).estado
      assert_equal 0, @partida.reload.pistas_usadas
    end
  end

  test "no permite pedir pistas antes de jugar" do
    @partida.update!(iniciado_at: nil)

    assert_equal :sin_iniciar, pedir.estado
    assert_equal 0, @partida.reload.pistas_usadas
  end

  test "un pedido pendiente no modifica una partida que acaba de terminar" do
    pendiente = SolicitudDePista.new(jugador: @jugador, partida: Partida.find(@partida.id), pistas_previas: 0)
    RendicionDePartida.call(jugador: @jugador, partida: @partida)
    originales = @partida.reload.attributes

    assert_equal :terminada, pendiente.call.estado
    assert_equal originales, @partida.reload.attributes
  end

  test "un acierto impide seguir pidiendo pistas" do
    @partida.update!(resuelto_at: Time.current, puntos: 100)
    originales = @partida.attributes

    assert_equal :terminada, pedir.estado
    assert_equal originales, @partida.reload.attributes
  end

  test "rechaza partidas ajenas y jugadores bloqueados" do
    otro = Jugador.create!(nombre: "Otra")
    resultado = SolicitudDePista.call(jugador: otro, partida: @partida, pistas_previas: 0)
    assert_equal :partida_ajena, resultado.estado
    assert_nil resultado.partida

    Jugador.find(@jugador.id).update!(bloqueado: true)
    assert_equal :jugador_bloqueado, pedir.estado
    assert_equal 0, @partida.reload.pistas_usadas
  end

  test "un cambio de identidad invalida también los pedidos pendientes" do
    pendiente = SolicitudDePista.new(jugador: @jugador, partida: @partida, pistas_previas: 0)
    CambioDeJugador.call(jugador: Jugador.find(@jugador.id), nombre: "Nueva", confirmado: true)

    assert_equal :identidad_retirada, pendiente.call.estado
    assert_equal 0, @partida.reload.pistas_usadas
  end

  private
    def pedir(previas: @partida.pistas_usadas)
      SolicitudDePista.call(jugador: @jugador, partida: @partida, pistas_previas: previas)
    end
end
