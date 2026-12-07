class NodoChatbot < ApplicationRecord
  has_many :opciones_entrantes, class_name: "OpcionChatbot", foreign_key: :destino_id,
           inverse_of: :destino, dependent: :restrict_with_error
  has_many :opciones, -> { order(:id) }, class_name: "OpcionChatbot", foreign_key: :origen_id,
           inverse_of: :origen, dependent: :destroy
  accepts_nested_attributes_for :opciones, allow_destroy: true, reject_if: :all_blank

  validates :clave, presence: true, uniqueness: true
  validates :mensaje, presence: true
  validate :conservar_clave, on: :update, if: :will_save_change_to_clave?
  validate :ejemplo_fuera_del_catalogo, if: :will_save_change_to_ejemplo?
  before_destroy :proteger_bienvenida, prepend: true

  def bienvenida?
    clave == "bienvenida"
  end

  def accesible_desde_tipos?
    opciones_entrantes.joins(:origen).exists?(nodos_chatbot: { clave: "tipos" })
  end

  def self.enunciados_activos
    Criptico.where(activo: true).pluck(:enunciado).map { |texto| NormalizadorDeTexto.normalizar(texto) }
  end

  def ejemplo_visible(enunciados = nil)
    return if ejemplo.blank?

    texto = NormalizadorDeTexto.normalizar(ejemplo)
    ejemplo unless (enunciados || self.class.enunciados_activos).any? { |enunciado| texto.include?(enunciado) }
  end

  private

  def conservar_clave
    errors.add(:clave, "no se puede cambiar después de crear el nodo")
  end

  def ejemplo_fuera_del_catalogo
    if ejemplo.present? && ejemplo_visible.nil?
      errors.add(:ejemplo, "contiene el enunciado de un críptico activo")
    end
  end

  def proteger_bienvenida
    if clave_in_database == "bienvenida"
      errors.add(:base, "La bienvenida es el inicio del recorrido y no se puede eliminar.")
      throw :abort
    end
  end
end
