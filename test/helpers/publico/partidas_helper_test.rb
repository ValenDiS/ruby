require "test_helper"

class Publico::PartidasHelperTest < ActionView::TestCase
  setup do
    @partida = Partida.new(criptico: cripticos(:mate), pistas_usadas: 0)
  end

  test "no resalta fragmentos antes de la segunda pista" do
    [ 0, 1 ].each do |pistas|
      @partida.pistas_usadas = pistas
      assert_empty enunciado.css("mark")
      assert_equal @partida.criptico.enunciado, enunciado.text
    end
  end

  test "resalta la definición y recién en la tercera pista agrega indicador y material" do
    @partida.pistas_usadas = 2
    assert_equal "la infusión argentina", enunciado.at_css("mark[data-pista=definiciones]").text
    assert_empty enunciado.css("mark[data-pista=indicadores], mark[data-pista=material]")

    @partida.pistas_usadas = 3
    assert_equal "esconde", enunciado.at_css("mark[data-pista=indicadores]").text
    assert_equal "cama tejida", enunciado.at_css("mark[data-pista=material]").text
    assert_equal @partida.criptico.enunciado, enunciado.text
  end

  test "preserva mayúsculas, repeticiones y categorías superpuestas" do
    @partida.criptico = Criptico.new(enunciado: "La CASA casa", definiciones: [ "casa" ],
                                    indicadores: [ "CASA" ], material: [ "La CASA" ])
    @partida.pistas_usadas = 3

    assert_equal "La CASA casa", enunciado.text
    assert_equal 2, enunciado.css("mark[data-pista~=definiciones]").count
    compartido = enunciado.at_css("mark[data-pista~=definiciones][data-pista~=indicadores][data-pista~=material]")
    assert_equal "CASA", compartido.text
    assert_equal "Definición y Indicador y Material", compartido["title"]
    assert_empty enunciado.css("mark mark")
  end

  test "una doble definición resalta ambos fragmentos" do
    @partida.criptico = Criptico.new(enunciado: "Capital o dinero", definiciones: [ "Capital", "dinero" ])
    @partida.pistas_usadas = 2

    assert_equal [ "Capital", "dinero" ], enunciado.css("mark").map(&:text)
  end

  test "el texto y los fragmentos se tratan como contenido y no como HTML ni expresiones regulares" do
    texto = "<script>alert('hola')</script> & a.b (casa)"
    @partida.criptico = Criptico.new(enunciado: texto, definiciones: [ "<script>alert('hola')</script>", "a.b (casa)" ])
    @partida.pistas_usadas = 2

    assert_empty enunciado.css("script")
    assert_equal texto, enunciado.text
    assert_equal 2, enunciado.css("mark").count
  end

  private
    def enunciado
      Nokogiri::HTML.fragment(enunciado_con_pistas(@partida))
    end
end
