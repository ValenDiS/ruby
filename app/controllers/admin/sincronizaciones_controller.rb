class Admin::SincronizacionesController < Admin::BaseController
  def index
    @sincronizaciones = Sincronizacion.recientes.includes(:user).limit(50)
    @url_fuente = Configuracion.actual.url_fuente
  end

  def show
    @sincronizacion = Sincronizacion.find(params[:id])
  end

  # Botón «Sincronizar ahora»: usa la URL guardada en Configuración.
  def create
    sincronizacion = SincronizadorDeCripticos.new(url: Configuracion.actual.url_fuente, usuario: Current.user).call
    redirect_to admin_sincronizacion_path(sincronizacion)
  end
end
