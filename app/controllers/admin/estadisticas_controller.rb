class Admin::EstadisticasController < Admin::BaseController
  PERIODOS = [ 7, 30, 90 ].freeze

  def show
    @dias = PERIODOS.find { |dias| dias.to_s == params[:dias] } || 30
    @estadisticas = EstadisticasDeJuego.new(dias: @dias).call
  end
end
