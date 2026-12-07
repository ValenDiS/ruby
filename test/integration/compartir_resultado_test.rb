require "test_helper"

class CompartirResultadoTest < ActionDispatch::IntegrationTest
  setup do
    post jugador_path, params: { jugador: { nombre: "Compartidor" } }
    @jugador = Jugador.find_by!(nombre: "Compartidor")
    @criptico = cripticos(:mate)
  end

  test "al terminar la partida ofrece compartir por WhatsApp sin la respuesta" do
    partida = @jugador.partidas.create!(criptico: @criptico, iniciado_at: 2.minutes.ago,
                                        resuelto_at: 1.minute.ago, intentos: 1, puntos: 105)

    get partida_path(partida)

    assert_select "a[href^='https://api.whatsapp.com/send?text=']", text: "Compartir por WhatsApp" do |enlaces|
      texto = CGI.unescape(enlaces.first["href"].delete_prefix("https://api.whatsapp.com/send?text="))
      assert_includes texto, "105 puntos"
      assert_not_includes texto.upcase, @criptico.respuesta
    end
  end

  test "mientras se juega no aparece el botón de compartir" do
    partida = @jugador.partidas.create!(criptico: @criptico, iniciado_at: 1.minute.ago)

    get partida_path(partida)

    assert_select "a", text: "Compartir por WhatsApp", count: 0
  end
end
