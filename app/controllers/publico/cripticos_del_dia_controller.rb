class Publico::CripticosDelDiaController < Publico::BaseController
  before_action :requerir_jugador, only: :create

  def show
    @criptico = CripticoDelDia.new.criptico
    @partida = jugador_actual.partidas.find_by(criptico: @criptico) if jugador_actual && @criptico
  end

  def create
    resultado = AsignadorDelCripticoDelDia.call(jugador: jugador_actual)

    case resultado.estado
    when :asignada, :retomada, :ya_jugado
      redirect_to partida_path(resultado.partida), status: :see_other
    when :identidad_retirada
      redirect_to new_jugador_path, status: :see_other
    when :jugador_bloqueado
      redirect_to root_path, status: :see_other
    when :otra_en_curso, :sin_criptico_del_dia
      redirect_to criptico_del_dia_path, alert: t("juego.errores.#{resultado.estado}"), status: :see_other
    end
  end
end
