require "test_helper"

class TextoDeBienvenidaTest < ActionDispatch::IntegrationTest
  test "el inicio muestra el texto de bienvenida configurado en el admin" do
    Configuracion.actual.update!(texto_bienvenida: "Hola, jugadores")

    get root_path

    assert_response :success
    assert_select "main p.lead", "Hola, jugadores"
  end
end
