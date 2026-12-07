# Datos iniciales del sistema. Es idempotente: se puede correr varias veces sin duplicar nada.
# Se cargan con bin/rails db:seed (o junto con la base con bin/rails db:setup).

# Primer administrador del backend (no hay registro público).
# Las credenciales se pueden cambiar con las variables de entorno ADMIN_EMAIL y ADMIN_PASSWORD.
admin_email = ENV.fetch("ADMIN_EMAIL", "admin@rubipticos.com")

User.find_or_create_by!(email_address: admin_email) do |user|
  user.password = ENV.fetch("ADMIN_PASSWORD", "admin1234")
  user.rol = :admin
end

puts "Admin: #{admin_email}"

# Editor de puntajes de prueba, para ver qué secciones del backend le quedan bloqueadas.
User.find_or_create_by!(email_address: "editor@rubipticos.com") do |user|
  user.password = "editor1234"
  user.rol = :editor_puntajes
end

# Configuración general (URL de la fuente y texto de bienvenida) con sus valores por defecto.
Configuracion.actual

# Valores iniciales del puntaje: 100 puntos por tipo y multiplicadores 1, 2 y 3.
Criptico::TIPOS.each do |tipo|
  PuntajePorTipo.find_or_create_by!(tipo: tipo) { |puntaje| puntaje.puntos = 100 }
end

{ "facil" => 1, "medio" => 2, "avanzado" => 3 }.each do |dificultad, valor|
  MultiplicadorDificultad.find_or_create_by!(dificultad: dificultad) { |multiplicador| multiplicador.valor = valor }
end

# Catálogo de crípticos: se trae de la API con el mismo sincronizador que usa el admin.
load Rails.root.join("db/seeds/cripticos.rb")

# Críptico del día: si todavía no hay ninguno reservado, se reservan 3 por dificultad.
# Esos no salen en «Jugar»: se juegan solo el día que les toca. Si el admin ya eligió
# otros desde el listado de crípticos, no se toca su elección.
unless Criptico.where(elegible_dia: true).exists?
  Criptico::DIFICULTADES.each do |dificultad|
    reservados = Criptico.jugables.where(dificultad: dificultad).order(id_fuente: :desc).limit(3).pluck(:id)
    Criptico.where(id: reservados).update_all(elegible_dia: true)
  end
end

load Rails.root.join("db/seeds/chatbot.rb")
load Rails.root.join("db/seeds/jugadores_y_partidas.rb")
