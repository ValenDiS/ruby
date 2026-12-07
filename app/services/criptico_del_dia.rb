# Elige el críptico del día entre los elegibles (Criptico.elegibles_del_dia).
# Depende solo de la fecha: no hay azar ni datos del jugador, así que todos
# ven el mismo críptico ese día y al día siguiente pasa al próximo de la lista.
#
# La primera vez que se calcula una fecha, la elección se guarda (EleccionDelDia).
# Así, si el admin cambia los elegibles a mitad del día, el de hoy no cambia.
#
#   CripticoDelDia.new.criptico                   # => el de hoy
#   CripticoDelDia.new(Date.new(2026, 12, 1)).criptico
#   CripticoDelDia.new.es?(criptico)              # => true / false
class CripticoDelDia
  def initialize(fecha = Date.current)
    @fecha = fecha
  end

  def criptico
    return @criptico if defined?(@criptico)

    @criptico = guardado || elegir_y_guardar
  end

  def es?(otro)
    criptico.present? && criptico == otro
  end

  private
    # Las fechas pasadas conservan su elección para el puntaje y los resultados.
    # Para hoy, si el admin lo desactivó, se elige otro que se pueda jugar.
    def guardado
      eleccion = EleccionDelDia.find_by(fecha: @fecha)
      return unless eleccion

      eleccion.criptico if @fecha < Date.current || eleccion.criptico.jugable?
    end

    def elegir_y_guardar
      elegido = elegir
      return unless elegido

      EleccionDelDia.find_or_initialize_by(fecha: @fecha).update!(criptico: elegido)
      elegido
    rescue ActiveRecord::RecordNotUnique
      # Otro pedido la guardó al mismo tiempo: vale la que quedó en la base.
      EleccionDelDia.find_by!(fecha: @fecha).criptico
    end

    # Se ordenan por id_fuente (el id de la API), que es el mismo en todas las bases.
    # El número de día juliano avanza de a 1 por día, así que se recorren todos en orden.
    def elegir
      elegibles = Criptico.elegibles_del_dia.order(:id_fuente)
      cantidad = elegibles.count
      elegibles.offset(@fecha.jd % cantidad).first unless cantidad.zero?
    end
end
