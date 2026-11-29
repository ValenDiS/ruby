# Carga inicial del catálogo de crípticos usando el mismo sincronizador que el admin.
# Se llama desde db/seeds.rb, después de crear la Configuración. Usa la URL guardada ahí,
# salvo que se defina la variable CRIPTICOS_URL (por ejemplo, para un servidor local:
# http://localhost:8000/v1/cryptics.json).
puts "Sincronizando crípticos desde #{SincronizadorDeCripticos.url_configurada}..."
sincronizacion = SincronizadorDeCripticos.new.call
puts "  #{sincronizacion.resumen}"
sincronizacion.detalle_rechazados.each do |rechazo|
  puts "  Rechazado #{rechazo["id"]}: #{rechazo["motivo"]}"
end
