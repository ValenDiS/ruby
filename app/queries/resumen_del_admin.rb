# Números que muestra el panel de inicio del admin.
class ResumenDelAdmin
  def cripticos_jugables
    Criptico.jugables.count
  end

  def cripticos_elegibles_del_dia
    Criptico.elegibles_del_dia.count
  end

  def criptico_de_hoy
    CripticoDelDia.new.criptico
  end

  def jugadores
    Jugador.count
  end

  def jugadores_bloqueados
    Jugador.where(bloqueado: true).count
  end

  def partidas_resueltas_hoy
    Partida.resueltas.where(resuelto_at: Time.current.all_day).count
  end

  def ultima_sincronizacion
    Sincronizacion.recientes.first
  end
end
