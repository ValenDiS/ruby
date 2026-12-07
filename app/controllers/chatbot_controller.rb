class ChatbotController < ApplicationController
  allow_unauthenticated_access only: :show if respond_to?(:allow_unauthenticated_access)

  def show
    nodos = NodoChatbot.includes(opciones: :destino)
    clave = params[:nodo]
    clave = "bienvenida" unless clave.is_a?(String) && clave.present?
    @nodo = nodos.find_by(clave:)
    @nodo ||= nodos.find_by(clave: "bienvenida") unless clave == "bienvenida"
    @enlace_a_tipos = @nodo&.accesible_desde_tipos?
    return unless turbo_frame_request?

    @historial = cargar_historial
    if ([ @nodo ] + @historial).compact.any? { |nodo| nodo.ejemplo.present? }
      @enunciados_activos = NodoChatbot.enunciados_activos
    end
  end

  private

  def cargar_historial
    claves = params[:historial]
    return [] unless claves.is_a?(Array)

    claves = claves.grep(String).uniq - [ @nodo&.clave ]
    NodoChatbot.where(clave: claves).to_a
  end
end
