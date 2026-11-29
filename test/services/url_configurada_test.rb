require "test_helper"

# SincronizadorDeCripticos.url_configurada: la URL que usan db:seed y la tarea rake.
class UrlConfiguradaTest < ActiveSupport::TestCase
  def con_variable_de_entorno(valor)
    anterior = ENV["CRIPTICOS_URL"]
    ENV["CRIPTICOS_URL"] = valor
    yield
  ensure
    ENV["CRIPTICOS_URL"] = anterior
  end

  test "sin CRIPTICOS_URL usa la URL guardada por el admin en Configuración" do
    Configuracion.actual.update!(url_fuente: "https://mi-fork.github.io/cryptics-api/v1/cryptics.json")

    con_variable_de_entorno(nil) do
      assert_equal "https://mi-fork.github.io/cryptics-api/v1/cryptics.json", SincronizadorDeCripticos.url_configurada
    end
  end

  test "CRIPTICOS_URL tiene prioridad sobre la Configuración" do
    con_variable_de_entorno("http://localhost:8000/v1/cryptics.json") do
      assert_equal "http://localhost:8000/v1/cryptics.json", SincronizadorDeCripticos.url_configurada
    end
  end
end
