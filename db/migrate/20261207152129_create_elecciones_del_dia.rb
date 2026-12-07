class CreateEleccionesDelDia < ActiveRecord::Migration[8.1]
  def change
    # Guarda qué críptico salió cada día, así no cambia aunque el admin cambie los elegibles.
    create_table :elecciones_del_dia do |t|
      t.date :fecha, null: false
      t.references :criptico, null: false, foreign_key: true

      t.timestamps
    end
    add_index :elecciones_del_dia, :fecha, unique: true
  end
end
