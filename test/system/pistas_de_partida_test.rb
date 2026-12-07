require "application_system_test_case"

class PistasDePartidaSystemTest < ApplicationSystemTestCase
  test "pide pistas con Turbo, conserva el reloj y puede terminar la partida" do
    visit root_path
    click_link "Elegir nombre"
    fill_in "Nombre", with: "Curiosa"
    click_button "Guardar nombre"
    assert_text "Hola, Curiosa"
    within("nav") { click_link "Jugar" }
    choose "Fácil"
    click_button "Asignar críptico"
    assert_text "Tu próximo críptico"
    assert_no_text cripticos(:mate).enunciado
    click_button "Jugar"
    assert_selector "#enunciado-criptico"

    # Si Turbo actualizara toda la página, se perdería esta referencia al reloj.
    page.execute_script("window.relojOriginal = document.querySelector('[data-controller=cronometro]')")
    fill_in "Tu respuesta", with: "CASA"
    4.times do |numero|
      click_button "Pedir pista"
      assert_text "Pistas usadas: #{numero + 1} de 4"
      assert_equal "CASA", find_field("Tu respuesta").value
      assert page.evaluate_script("window.relojOriginal === document.querySelector('[data-controller=cronometro]')")
      assert_no_text "Respuesta:"
      assert_no_text cripticos(:mate).explicacion
      if numero < 3
        assert_no_text cripticos(:mate).ayuda
      end
    end

    assert_no_button "Pedir pista"
    assert_text cripticos(:mate).ayuda
    assert_selector "mark[data-pista=definiciones]", text: "la infusión argentina"
    assert_selector "mark[data-pista=indicadores]", text: "esconde"
    assert_selector "mark[data-pista=material]", text: "cama tejida"

    click_button "Responder"
    assert_text "Intentos restantes: 4"
    assert_text "Pistas usadas: 4 de 4"
    click_link "Volver al inicio"
    within("nav") { click_link "Jugar" }
    assert_text "Pistas usadas: 4 de 4"
    fill_in "Tu respuesta", with: " mÁ tE! "
    click_button "Responder"

    assert_text "Partida resuelta"
    assert_text cripticos(:mate).explicacion
    assert_no_button "Pedir pista"
    partida = Jugador.find_by!(nombre: "Curiosa").partidas.sole
    assert_equal 4, partida.pistas_usadas
    assert_equal 2, partida.intentos
    assert_operator partida.puntos, :>=, 10
    assert partida.resuelta?
  end
end
