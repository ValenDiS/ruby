# Le da al jugador una partida con el críptico del día.
# Si ya la había empezado la retoma, y si ya la terminó no le da otra.
class AsignadorDelCripticoDelDia
  Resultado = Data.define(:partida, :estado) do
    def exitoso?
      estado.in?(%i[ asignada retomada ])
    end
  end

  def self.call(jugador:, criptico_del_dia: CripticoDelDia.new)
    new(jugador: jugador, criptico_del_dia: criptico_del_dia).call
  end

  def initialize(jugador:, criptico_del_dia:)
    @jugador = jugador
    @token = jugador.token
    @criptico = criptico_del_dia.criptico
  end

  def call
    return resultado(:sin_criptico_del_dia) unless @criptico

    @jugador.with_lock { asignar }
  end

  private
    def asignar
      return resultado(:identidad_retirada) unless @jugador.token == @token
      return resultado(:jugador_bloqueado) if @jugador.bloqueado?

      partida = @jugador.partidas.find_by(criptico: @criptico)
      return resultado(:ya_jugado, partida) if partida&.terminada?
      return resultado(:retomada, partida) if partida

      # Igual que con las otras partidas: una sola abierta a la vez.
      abierta = @jugador.partida_abierta
      return resultado(:otra_en_curso, abierta) if abierta

      resultado(:asignada, @jugador.partidas.create!(criptico: @criptico))
    end

    def resultado(estado, partida = nil)
      Resultado.new(partida: partida, estado: estado)
    end
end
