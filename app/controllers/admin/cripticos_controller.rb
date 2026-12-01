class Admin::CripticosController < Admin::BaseController
  def index
    @filtros = params.permit(:dificultad, :tipo, :estado, :origen, :del_dia)
    @cripticos = FiltroDeCripticos.new(**@filtros.to_h.symbolize_keys).call.order(:id_fuente)
    @origenes = Criptico.distinct.order(:origen).pluck(:origen).compact
    @estadisticas = EstadisticasDeCriptico.new(@cripticos).call
    @criptico_de_hoy = CripticoDelDia.new.criptico
  end

  # Activar/desactivar y marcar/desmarcar como elegible para el críptico del día.
  def update
    criptico = Criptico.find(params[:id])

    if criptico.update(params.expect(criptico: [ :activo, :elegible_dia ]))
      redirect_back_or_to admin_cripticos_path, notice: "Críptico #{criptico.id_fuente} actualizado."
    else
      redirect_back_or_to admin_cripticos_path, alert: criptico.errors.full_messages.to_sentence
    end
  end
end
