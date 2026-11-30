class Admin::NodosChatbotController < Admin::BaseController
  before_action :buscar_nodo, only: %i[edit update destroy]
  rescue_from ActiveRecord::RecordNotUnique, with: :mostrar_duplicado

  def index
    @nodos = NodoChatbot.order(:clave)
  end

  def new
    @nodo = NodoChatbot.new
    preparar_formulario
  end

  def create
    @nodo = NodoChatbot.new(nodo_params)
    if @nodo.save
      redirect_to edit_admin_nodo_chatbot_path(@nodo), notice: "Tema creado."
    else
      preparar_formulario
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    preparar_formulario
  end

  def update
    if @nodo.update(nodo_params)
      redirect_to edit_admin_nodo_chatbot_path(@nodo), notice: "Cambios guardados.", status: :see_other
    else
      preparar_formulario
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @nodo.destroy
      redirect_to admin_nodos_chatbot_path, notice: "Tema eliminado.", status: :see_other
    else
      redirect_to edit_admin_nodo_chatbot_path(@nodo), alert: @nodo.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private

  def buscar_nodo
    @nodo = NodoChatbot.find(params[:id])
  end

  def preparar_formulario
    @destinos = NodoChatbot.order(:clave).pluck(:clave, :id)
    @nodo.opciones.build unless @nodo.opciones.any?(&:new_record?)
  end

  def mostrar_duplicado
    @nodo.errors.add(:base, "Cada tema debe tener una clave única y un solo botón por destino.")
    preparar_formulario
    render @nodo.new_record? ? :new : :edit, status: :unprocessable_entity
  end

  def nodo_params
    params.expect(nodo_chatbot: [ :clave, :mensaje, :ejemplo, opciones_attributes: [ [ :id, :texto, :destino_id, :_destroy ] ] ])
  end
end
