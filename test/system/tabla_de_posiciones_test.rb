require "application_system_test_case"

class TablaDePosicionesSystemTest < ApplicationSystemTestCase
  test "un visitante abre el ranking desde el menú móvil y cambia de pestaña y dificultad" do
    page.current_window.resize_to(390, 844)
    visit root_path
    within "nav[aria-label='Menú del sitio']" do
      find("button.navbar-toggler[aria-label='Abrir menú']").click
      click_link "Tabla de posiciones"
    end

    assert_current_path tabla_de_posiciones_path
    assert_selector "h1", text: "Tabla de posiciones"
    click_link "Histórico"
    select "Fácil", from: "Dificultad"
    click_button "Filtrar"

    assert_current_path(/dificultad=facil/)
    assert_selector "a[aria-current='page']", text: "Histórico"
    assert_equal "facil", find_field("Dificultad").value
    assert_selector ".table-responsive tbody", text: "Pedrito"
    assert page.evaluate_script("document.documentElement.scrollWidth === window.innerWidth")

    click_link "Mejores rachas"
    assert_current_path tabla_de_posiciones_path(pestana: "rachas")
    assert_no_field "Dificultad"
  end
end
