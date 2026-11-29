class AddForeignKeySincronizacionesUsers < ActiveRecord::Migration[8.1]
  def change
    # user_id sigue siendo opcional: la carga inicial (db:seed) la hace el sistema, sin usuario.
    # Si alguna vez se borra un usuario, sus sincronizaciones quedan en el historial con user_id NULL.
    add_foreign_key :sincronizaciones, :users, on_delete: :nullify
  end
end
