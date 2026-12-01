class Publico::PosicionesController < Publico::BaseController
  def index
    @pestana = params[:pestana].presence_in(TablaDePosiciones::PESTANAS) || "semana"
    @dificultad = params[:dificultad].presence_in(Criptico::DIFICULTADES) unless @pestana == "rachas"
    @tabla = TablaDePosiciones.new(pestana: @pestana, dificultad: @dificultad, jugador_actual: jugador_actual).call
  end
end
