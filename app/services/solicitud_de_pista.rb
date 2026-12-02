class SolicitudDePista
  Resultado = Data.define(:partida, :estado)

  def self.call(...)
    new(...).call
  end

  def initialize(jugador:, partida:, pistas_previas:)
    @jugador = jugador
    @token = jugador.token
    @partida = partida
    @pistas_previas = pistas_previas
  end

  def call
    @jugador.with_lock do
      if @jugador.token != @token
        resultado(:identidad_retirada)
      elsif @jugador.bloqueado?
        resultado(:jugador_bloqueado)
      else
        @partida.with_lock { pedir }
      end
    end
  end

  private
    def pedir
      return resultado(:partida_ajena) unless @partida.jugador_id == @jugador.id
      return resultado(:terminada, @partida) if @partida.terminada?
      return resultado(:sin_iniciar, @partida) unless @partida.iniciada?
      return resultado(:sin_pistas, @partida) if @partida.pistas_usadas == Partida::MAXIMO_PISTAS
      unless @pistas_previas.is_a?(Integer) && @pistas_previas == @partida.pistas_usadas
        return resultado(:pistas_desactualizadas, @partida)
      end

      @partida.update!(pistas_usadas: @partida.pistas_usadas + 1)
      resultado(:pista_revelada, @partida)
    end

    def resultado(estado, partida = nil)
      Resultado.new(partida: partida, estado: estado)
    end
end
