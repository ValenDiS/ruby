# Calcula el top de una pestaña y conserva la fila del jugador aunque quede fuera.
class TablaDePosiciones
  LIMITE = 20
  PESTANAS = %w[semana historico rachas].freeze
  Resultado = Data.define(:top, :fila_jugador)
  Fila = Data.define(:posicion, :jugador_id, :nombre, :puntos, :resueltos, :tiempo_promedio,
                     :porcentaje_sin_pistas, :racha_actual, :mejor_racha)
  Puntaje = Data.define(:puntos, :resueltos, :tiempo_promedio, :porcentaje_sin_pistas)
  SIN_RESUELTAS = Puntaje.new(0, 0, nil, nil)

  def initialize(pestana: :semana, dificultad: nil, jugador_actual: nil)
    @pestana = pestana.to_s
    @dificultad = dificultad.presence
    @jugador_id = jugador_actual&.id
  end

  def call
    ahora = Time.current
    puntajes = puntajes_por_jugador(ahora)
    case @pestana
    when "semana", "historico"
      jugadores = Jugador.visibles.where(id: puntajes.keys).sort_by do |jugador|
        puntaje = puntajes.fetch(jugador.id)
        [ -puntaje.puntos, puntaje.tiempo_promedio, jugador.id ]
      end
    when "rachas"
      activos = jugadores_con_racha(ahora)
      rachas = CalculadorDeRacha.para_jugadores(activos, hoy: ahora.to_date)
      jugadores = activos.sort_by { |jugador| [ -rachas.fetch(jugador.id).actual, jugador.id ] }
    else
      raise ArgumentError, "Pestaña de posiciones desconocida: #{@pestana}"
    end

    posiciones = {}
    jugadores.each_with_index do |jugador, indice|
      posiciones[jugador] = indice + 1 if indice < LIMITE || jugador.id == @jugador_id
    end
    rachas ||= CalculadorDeRacha.para_jugadores(posiciones.keys, hoy: ahora.to_date)
    filas = posiciones.map do |jugador, posicion|
      puntaje = puntajes.fetch(jugador.id, SIN_RESUELTAS)
      racha = rachas.fetch(jugador.id)
      Fila.new(posicion:, jugador_id: jugador.id, nombre: jugador.nombre, **puntaje.to_h,
               racha_actual: racha.actual, mejor_racha: racha.mejor)
    end
    Resultado.new(filas.first(LIMITE), filas.find { |fila| fila.jugador_id == @jugador_id })
  end

  private

  def puntajes_por_jugador(ahora)
    partidas = Partida.resueltas.joins(:jugador).merge(Jugador.visibles)
    partidas = partidas.where(resuelto_at: ahora.all_week(:monday)) if @pestana == "semana"
    reinicio = Configuracion.actual.tabla_reiniciada_at
    partidas = partidas.where("resuelto_at > ?", reinicio) if reinicio
    if @dificultad && @pestana != "rachas"
      partidas = partidas.joins(:criptico).where(cripticos: { dificultad: @dificultad })
    end

    # Promediar milisegundos enteros evita que el error de julianday altere un desempate.
    partidas.group(:jugador_id).pluck(
      :jugador_id, Arel.sql("COALESCE(SUM(puntos), 0)"), Arel.sql("COUNT(*)"),
      Arel.sql("AVG(ROUND((#{Partida::SEGUNDOS_RESOLVIENDO_SQL}) * 1000)) / 1000.0"),
      Arel.sql("AVG(CASE WHEN pistas_usadas = 0 THEN 100.0 ELSE 0.0 END)")
    ).to_h do |id, puntos, resueltos, tiempo, sin_pistas|
      [ id, Puntaje.new(puntos, resueltos, tiempo, sin_pistas.round(1)) ]
    end
  end

  def jugadores_con_racha(ahora)
    desde_ayer = ahora.yesterday.beginning_of_day..ahora.end_of_day
    terminadas = Partida.where(resuelto_at: desde_ayer).or(Partida.where(rendido_at: desde_ayer))
    Jugador.visibles.where(id: terminadas.select(:jugador_id))
  end
end
