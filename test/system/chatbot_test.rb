require "application_system_test_case"

class ChatbotTest < ApplicationSystemTestCase
  def teardown
    # Chrome rechaza el borrado del origen "*" de Capybara 3.40. Cerrar el navegador descarta la sesión.
    page.driver.quit
    super
  end

  test "el administrador agrega un tema y lo enlaza desde la bienvenida" do
    load Rails.root.join("db/seeds/chatbot.rb")
    visit new_session_path
    fill_in "Email", with: users(:admin).email_address
    fill_in "Contraseña", with: "password"
    click_button "Ingresar"
    click_link "Chatbot"
    click_link "Nuevo tema"
    fill_in "Clave del tema", with: "duracion"
    fill_in "Mensaje", with: "Podés tomarte el tiempo que necesites."
    click_button "Guardar"
    assert_text "Tema creado."
    click_link "Volver a los temas"
    click_link "bienvenida"
    within_fieldset "Agregar botón (opcional)" do
      fill_in "Texto del botón", with: "¿Hay límite de tiempo?"
      select "duracion", from: "Tema de destino"
    end
    click_button "Guardar"
    assert_text "Cambios guardados."

    click_button "Salir"
    visit chatbot_path
    within "main" do
      click_link "¿Hay límite de tiempo?"
      assert_text "Podés tomarte el tiempo que necesites."
      click_link "Volver al menú"
      assert_text "¿Qué querés aprender?"
    end
  end

  test "un visitante recorre la guía, retoma el tema en otra página y vuelve al menú" do
    load Rails.root.join("db/seeds/chatbot.rb")
    visit root_path
    click_link "Cómo se juega"

    within "dialog[open]" do
      click_link "Los tipos de crípticos"
      click_link "Anagrama"
      assert_text "Con las cuatro letras de SACO podés formar CAOS."
      click_button "Cerrar"
    end
    assert_no_selector "dialog[open]"
    assert_current_path root_path

    visit chatbot_path(nodo: "partes")
    within "main" do
      assert_text "Buscá la definición"
    end
    within "nav" do
      click_link "Cómo se juega"
    end
    within "dialog[open]" do
      assert_text "Con las cuatro letras de SACO podés formar CAOS."
      click_link "Volver al menú"
      assert_text "¿Qué querés aprender?"
      find_button("Cerrar").send_keys(:escape)
    end
    assert_no_selector "dialog[open]"
    assert_current_path chatbot_path(nodo: "partes")
  end
end
