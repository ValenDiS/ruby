require "application_system_test_case"

class ChatbotTest < ApplicationSystemTestCase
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
    assert_link "duracion", wait: 10
    click_link "bienvenida"
    assert_selector "main h1", exact_text: "Editar tema · bienvenida", wait: 10
    within_fieldset "Agregar botón (opcional)" do
      fill_in "Texto del botón", with: "¿Hay límite de tiempo?"
      select "duracion", from: "Tema de destino"
    end
    click_button "Guardar"
    assert_text "Cambios guardados."

    click_button "Salir"
    assert_current_path new_session_path
    visit root_path
    click_button "Cómo se juega"
    within "dialog[open]" do
      click_link "¿Hay límite de tiempo?"
      assert_selector ".chatbot-burbuja--asistente:last-child", text: "Podés tomarte el tiempo que necesites."
      click_link "Volver al menú"
      assert_selector ".chatbot-burbuja--asistente:last-child", text: /¿Qué querés aprender?/
    end
    assert_current_path root_path
  end

  test "un visitante conserva la conversación completa al reabrir la guía y volver al menú" do
    load Rails.root.join("db/seeds/chatbot.rb")
    visit root_path
    click_button "Cómo se juega"

    within "dialog[open]" do
      click_link "Los tipos de crípticos"
      click_link "Anagrama"
      assert_text "Con las cuatro letras de SACO podés formar CAOS."
      within ".chatbot-conversacion" do
        assert_selector ".chatbot-burbuja--asistente", count: 3
        elecciones = all(".chatbot-burbuja--jugador .chatbot-mensaje").map(&:text)
        assert_equal [ "Los tipos de crípticos", "Anagrama" ], elecciones
      end
      assert_no_link "Anagrama"
      click_button "Cerrar"
    end
    assert_no_selector "dialog[open]"
    assert_current_path root_path

    visit tabla_de_posiciones_path
    find("button.chatbot-lanzador").click
    assert_current_path tabla_de_posiciones_path
    within "dialog[open]" do
      assert_text "Con las cuatro letras de SACO podés formar CAOS."
      assert_selector ".chatbot-burbuja", count: 5
      assert_selector ".chatbot-burbuja--jugador", text: "Los tipos de crípticos"
      click_link "Ver otros tipos"
      click_link "Oculta"
      assert_selector ".chatbot-burbuja--asistente:last-child", text: /Leé el material de corrido/
      assert_selector ".chatbot-burbuja--asistente", text: /SACO podés formar CAOS/
      click_link "Volver al menú"
      assert_selector ".chatbot-burbuja--asistente:last-child", text: /¿Qué querés aprender?/
      assert_selector ".chatbot-burbuja", count: 11
      assert_selector ".chatbot-burbuja--jugador", text: "Volver al menú"
      find_button("Cerrar").send_keys(:escape)
    end
    assert_no_selector "dialog[open]"
    assert_current_path tabla_de_posiciones_path
    within("nav[aria-label='Menú del sitio']") { click_button "Cómo se juega" }
    assert_selector "dialog[open] .chatbot-burbuja", count: 11
  end
end
