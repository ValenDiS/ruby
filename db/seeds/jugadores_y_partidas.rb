# Cada fila indica: días atrás, estado, segundos, intentos y pistas usadas.
ejemplos = {
  "Demo Ana" => [
    [ 4, :resuelta, 45, 1, 0 ],
    [ 3, :resuelta, 90, 2, 0 ],
    [ 2, :resuelta, 180, 2, 1 ],
    [ 1, :resuelta, 60, 1, 0 ],
    [ 0, :resuelta, 120, 2, 0 ]
  ],
  "Demo Bruno" => [
    [ 2, :resuelta, 100, 2, 1 ],
    [ 1, :resuelta, 240, 3, 2 ],
    [ 0, :rendida, 300, 5, 3 ]
  ],
  "Demo Carla" => [
    [ 6, :resuelta, 240, 3, 2 ],
    [ 3, :resuelta, 420, 4, 3 ],
    [ 0, :resuelta, 600, 5, 4 ]
  ],
  "Demo Diego" => [
    [ 10, :resuelta, 50, 1, 0 ],
    [ 9, :resuelta, 150, 2, 1 ],
    [ 8, :resuelta, 250, 2, 0 ],
    [ 0, :resuelta, 80, 1, 0 ]
  ],
  "Demo Elena" => [
    [ 1, :resuelta, 75, 2, 1 ],
    [ 0, :rendida, 200, 3, 2 ],
    [ 0, :en_curso, 120, 1, 1 ]
  ]
}

Partida.transaction do
  grupos = Criptico.jugables.where(elegible_dia: false).order(:id_fuente).group_by(&:dificultad)
  cripticos = 5.times.flat_map do |indice|
    Criptico::DIFICULTADES.filter_map { |dificultad| grupos.fetch(dificultad, [])[indice] }
  end.first(5)

  if cripticos.size < 5
    puts "Jugadores de prueba: se necesitan al menos 5 crípticos jugables sin reserva para el día."
    next
  end

  ahora = Time.current
  ejemplos.each do |nombre, historial|
    # Un nombre ocupado puede pertenecer a un jugador real: no se modifica su historial.
    if Jugador.exists?(nombre_normalizado: Jugador.normalizar_nombre(nombre))
      puts "Jugador de prueba omitido: #{nombre} (el nombre ya existe)."
      next
    end

    jugador = Jugador.create!(nombre: nombre)
    historial.each_with_index do |(dias, estado, segundos, intentos, pistas), indice|
      dia = ahora.to_date - dias
      fin = [ ahora - dias.days - (historial.size - indice).minutes, dia.beginning_of_day ].max
      partida = jugador.partidas.build(
        criptico: cripticos.fetch(indice), iniciado_at: fin - segundos.seconds,
        intentos: intentos, pistas_usadas: pistas
      )

      case estado
      when :resuelta
        partida.resuelto_at = fin
        partida.puntos = CalculadorDePuntaje.new(partida, hoy: fin.to_date).calcular
      when :rendida
        partida.rendido_at = fin
        partida.puntos = 0
      end
      partida.save!
    end

    puts "Jugador de prueba: #{nombre} (#{historial.size} partidas)."
  end
end
