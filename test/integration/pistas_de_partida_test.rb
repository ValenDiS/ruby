require "test_helper"

class PistasDePartidaTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.zone.local(2026, 11, 22, 15, 30)
    post jugador_path, params: { jugador: { nombre: "Curiosa" } }
    @jugador = Jugador.find_by!(nombre: "Curiosa")
    post partidas_path, params: { dificultad: "facil" }
    @partida = @jugador.partidas.sole
    post iniciar_partida_path(@partida)
    @partida.reload
  end

  test "las cuatro pistas aparecen en orden y siguen disponibles al volver" do
    get partida_path(@partida)
    assert_select "#enunciado-criptico mark", count: 0
    assert_select "input[name=pistas_previas][value='0']"
    assert_not_includes response.body, "Tipo:"
    assert_sin_solucion

    pedir(0)
    assert_response :see_other
    follow_redirect!
    assert_select "strong", text: "Oculta"
    assert_select "#enunciado-criptico mark", count: 0
    assert_sin_solucion

    pedir(1)
    follow_redirect!
    assert_select "mark[data-pista=definiciones]", text: "la infusión argentina"
    assert_select "mark[data-pista=indicadores], mark[data-pista=material]", count: 0
    assert_sin_solucion

    pedir(2)
    follow_redirect!
    assert_select "mark[data-pista=indicadores]", text: "esconde"
    assert_select "mark[data-pista=material]", text: "cama tejida"
    assert_sin_solucion

    pedir(3)
    follow_redirect!
    assert_includes response.body, @partida.criptico.ayuda
    assert_select "form[action=?]", pedir_pista_partida_path(@partida), count: 0
    assert_select "h2", text: "Pistas usadas: 4 de 4"
    assert_sin_solucion(ayuda_visible: true)

    get new_partida_path
    assert_redirected_to partida_path(@partida)
    follow_redirect!
    assert_select "h2", text: "Pistas usadas: 4 de 4"
    assert_equal 4, @partida.reload.pistas_usadas
  end

  test "Turbo reemplaza solo enunciado y pistas sin enviar información futura" do
    pedir(0, turbo: true)

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_equal "no-store", response.headers["Cache-Control"]
    assert_select "turbo-stream[action=replace][target=?]", "pistas_partida_#{@partida.id}", count: 1
    assert_select "template" do
      assert_select "strong", text: "Oculta"
      assert_select "input[name=pistas_previas][value='1']"
      assert_select "mark", count: 0
      assert_select "[data-controller=cronometro]", count: 0
    end
    assert_sin_solucion
  end

  test "contadores alterados y formularios repetidos no consumen pistas" do
    [ nil, "-1", "4", "1", "0falso", [ "0" ], { numero: "0" } ].each do |contador|
      pedir(contador)
      assert_response :conflict
      assert_equal 0, @partida.reload.pistas_usadas
      assert_sin_solucion
    end

    pedir(0)
    pedir(0, turbo: true)
    assert_response :conflict
    assert_select "template [role=alert]", text: /Las pistas cambiaron/
    assert_select "template input[name=pistas_previas][value='1']"
    assert_equal 1, @partida.reload.pistas_usadas
  end

  test "no acepta una quinta pista ni atributos que pertenecen al servidor" do
    inicio = @partida.iniciado_at
    4.times do |previas|
      pedir(previas, extras: { pistas_usadas: 0, puntos: 9999, iniciado_at: 1.day.ago.iso8601, intentos: 5 })
    end
    pedir(3, turbo: true)

    assert_response :unprocessable_entity
    assert_select "template [role=alert]", text: /Ya usaste las cuatro pistas/
    assert_equal 4, @partida.reload.pistas_usadas
    assert_equal 0, @partida.intentos
    assert_equal inicio, @partida.iniciado_at
    assert_nil @partida.puntos
  end

  test "no revela pistas antes del inicio ni acepta operaciones después del cierre" do
    @partida.update!(iniciado_at: nil)
    pedir(0, turbo: true)
    assert_response :conflict
    assert_not_includes response.body, @partida.criptico.enunciado
    assert_sin_solucion
    assert_equal 0, @partida.reload.pistas_usadas

    post iniciar_partida_path(@partida)
    post rendirse_partida_path(@partida)
    originales = @partida.reload.attributes
    pedir(0, turbo: true)
    assert_redirected_to partida_path(@partida)
    assert_equal originales, @partida.reload.attributes
  end

  test "requiere identidad propia y habilitada" do
    visitante = open_session
    visitante.post pedir_pista_partida_path(@partida), params: { pistas_previas: "0" }
    visitante.assert_redirected_to new_jugador_path

    visitante.post jugador_path, params: { jugador: { nombre: "Otra" } }
    visitante.post pedir_pista_partida_path(@partida), params: { pistas_previas: "0" }
    visitante.assert_response :not_found

    @jugador.update!(bloqueado: true)
    pedir(0)
    assert_redirected_to root_path
    @jugador.update!(bloqueado: false)
    @jugador.regenerate_token
    pedir(0)
    assert_redirected_to new_jugador_path
    assert_equal 0, @partida.reload.pistas_usadas
  end

  test "una doble definición sin indicador, material ni ayuda conserva los cuatro niveles" do
    criptico = Criptico.create!(id_fuente: "doble-pistas", tipo: "doble_definicion", dificultad: "facil",
                               enunciado: "Capital o dinero", respuesta: "PLATA", enumeracion: "(5)",
                               definiciones: [ "Capital", "dinero" ])
    @partida.update!(criptico: criptico)
    4.times { |previas| pedir(previas) }
    get partida_path(@partida)

    assert_select "mark[data-pista=definiciones]", count: 2
    assert_includes response.body, "Este críptico no tiene indicador para resaltar."
    assert_includes response.body, "Este críptico no tiene material para resaltar."
    assert_includes response.body, "Este críptico no tiene ayuda adicional."
    assert_sin_solucion(ayuda_visible: true)
  end

  test "el acierto calcula 144 puntos con una pista, 240 segundos y cuatro días de racha" do
    criptico = Criptico.create!(id_fuente: "anagrama-medio", tipo: "anagrama", dificultad: "medio",
                               enunciado: "Amor loco da una fruta", enumeracion: "(4)", respuesta: "MORA",
                               definiciones: [ "una fruta" ], indicadores: [ "loco" ], material: [ "Amor" ],
                               explicacion: "AMOR reordenado forma MORA.")
    @partida.update!(criptico: criptico)
    3.times do |numero|
      anterior = criptico.dup
      anterior.update!(id_fuente: "racha-pistas-#{numero}")
      dia = (numero + 1).days.ago
      @jugador.partidas.create!(criptico: anterior, iniciado_at: dia - 1.minute, resuelto_at: dia, puntos: 100)
    end
    pedir(0)
    travel 240.seconds
    post responder_partida_path(@partida), params: { intento: { respuesta: "MORA", intentos_previos: "0" } }

    assert_response :see_other
    assert_equal 144, @partida.reload.puntos
    assert_equal 1, @partida.pistas_usadas
    assert_equal 240, @partida.segundos_jugados
    follow_redirect!
    assert_includes response.body, criptico.explicacion
    assert_select "form[action=?]", pedir_pista_partida_path(@partida), count: 0
    pedir(1)
    assert_equal 144, @partida.reload.puntos
    assert_equal 1, @partida.pistas_usadas
  end

  test "rendirse después de pedir pistas sigue dando cero puntos" do
    pedir(0)
    post rendirse_partida_path(@partida)

    assert_equal 0, @partida.reload.puntos
    assert_equal 1, @partida.pistas_usadas
    follow_redirect!
    assert_select "strong", text: @partida.criptico.respuesta
    assert_includes response.body, @partida.criptico.explicacion
  end

  private
    def pedir(previas, turbo: false, extras: {})
      headers = turbo ? { "Accept" => "text/vnd.turbo-stream.html, text/html" } : {}
      contador = previas.is_a?(Integer) ? previas.to_s : previas
      post pedir_pista_partida_path(@partida), params: { pistas_previas: contador }.merge(extras), headers: headers
    end

    def assert_sin_solucion(ayuda_visible: false)
      assert_not_includes response.body, @partida.criptico.respuesta
      assert_not_includes response.body, @partida.criptico.explicacion if @partida.criptico.explicacion.present?
      unless ayuda_visible || @partida.criptico.ayuda.blank?
        assert_not_includes response.body, @partida.criptico.ayuda
      end
    end
end
