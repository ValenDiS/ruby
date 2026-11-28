class Publico::RachasController < Publico::BaseController
  before_action :requerir_jugador

  def show
    @racha = CalculadorDeRacha.new(jugador_actual)
  end
end
