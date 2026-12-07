# Qué críptico fue el del día en cada fecha. Lo crea CripticoDelDia la primera vez
# que se calcula una fecha, y desde ahí esa fecha siempre devuelve el mismo críptico.
class EleccionDelDia < ApplicationRecord
  belongs_to :criptico

  validates :fecha, presence: true, uniqueness: true
end
