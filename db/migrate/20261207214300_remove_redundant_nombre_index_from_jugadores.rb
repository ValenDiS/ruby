class RemoveRedundantNombreIndexFromJugadores < ActiveRecord::Migration[8.1]
  def change
    remove_index :jugadores, :nombre, unique: true
  end
end
