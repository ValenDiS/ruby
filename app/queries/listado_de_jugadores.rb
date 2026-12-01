# Jugadores para el listado del admin, ordenados por puntos (y por nombre si empatan).
# Los puntos salen de una sola consulta agrupada y las rachas de CalculadorDeRacha.para_jugadores,
# así la tabla no hace una consulta por jugador.
#
#   ListadoDeJugadores.new.call.first.puntos # => 240
class ListadoDeJugadores
  Fila = Data.define(:jugador, :puntos, :racha)

  def call
    jugadores = Jugador.all.to_a
    puntos = Partida.resueltas.where(jugador_id: jugadores.map(&:id)).group(:jugador_id).sum(:puntos)
    rachas = CalculadorDeRacha.para_jugadores(jugadores)

    jugadores
      .map { |jugador| Fila.new(jugador: jugador, puntos: puntos.fetch(jugador.id, 0), racha: rachas.fetch(jugador.id).actual) }
      .sort_by { |fila| [ -fila.puntos, fila.jugador.nombre_normalizado ] }
  end
end
