class Admin::DashboardController < Admin::BaseController
  permitir_roles :admin, :editor_puntajes

  def show
    @resumen = ResumenDelAdmin.new if Current.user.admin?
  end
end
