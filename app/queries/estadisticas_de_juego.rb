# Las dos consultas cuentan las partidas que se iniciaron dentro del período.
class EstadisticasDeJuego
  PorJugador = Data.define(:nombre, :iniciadas, :resueltas, :rendidas) do
    def porcentaje_resuelto
      (100.0 * resueltas / iniciadas).round(1)
    end
  end

  Resultado = Data.define(:por_tipo, :por_jugador, :iniciadas, :resueltas, :rendidas) do
    def en_curso
      iniciadas - resueltas - rendidas
    end
  end

  def initialize(dias:)
    @dias = dias
  end

  def call
    ahora = Time.current
    desde = (ahora.to_date - (@dias - 1)).beginning_of_day
    partidas = Partida.where(iniciado_at: desde..ahora)
    por_tipo = partidas.joins(:criptico).group("cripticos.tipo").count
                       .sort_by { |tipo, iniciadas| [ -iniciadas, tipo ] }
    por_jugador = partidas.joins(:jugador).group("jugadores.id", "jugadores.nombre").order("jugadores.nombre").pluck(
      "jugadores.nombre", Arel.sql("COUNT(*)"), Arel.sql("COUNT(resuelto_at)"), Arel.sql("COUNT(rendido_at)")
    ).map do |nombre, iniciadas, resueltas, rendidas|
      PorJugador.new(nombre:, iniciadas:, resueltas:, rendidas:)
    end

    Resultado.new(
      por_tipo:, por_jugador:,
      iniciadas: por_jugador.sum(&:iniciadas),
      resueltas: por_jugador.sum(&:resueltas),
      rendidas: por_jugador.sum(&:rendidas)
    )
  end
end
