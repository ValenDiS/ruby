module Publico::PartidasHelper
  ESTILOS_DE_PISTAS = {
    definiciones: [ "Definición", "bg-warning-subtle" ],
    indicadores: [ "Indicador", "bg-info-subtle" ],
    material: [ "Material", "bg-success-subtle" ]
  }.freeze

  def formatear_tiempo(segundos)
    [ segundos / 3600, segundos / 60 % 60, segundos % 60 ].map { |valor| valor.to_s.rjust(2, "0") }.join(":")
  end

  def enunciado_con_pistas(partida)
    enunciado = partida.criptico.enunciado
    rangos = rangos_de_pistas(partida)
    cortes = [ 0, enunciado.length, *rangos.flat_map { |inicio, fin, _| [ inicio, fin ] } ].uniq.sort

    # Cada tramo se escapa por separado. Los solapamientos comparten un solo mark.
    safe_join(cortes.each_cons(2).map do |inicio, fin|
      categorias = rangos.filter_map { |desde, hasta, tipo| tipo if desde <= inicio && hasta >= fin }.uniq
      texto = enunciado[inicio...fin]
      if categorias.empty?
        texto
      else
        etiquetas = categorias.map { |tipo| ESTILOS_DE_PISTAS.fetch(tipo).first }
        tag.mark(texto, class: ESTILOS_DE_PISTAS.fetch(categorias.first).last,
                       title: etiquetas.join(" y "), data: { pista: categorias.join(" ") })
      end
    end)
  end

  private
    def rangos_de_pistas(partida)
      fragmentos = {}
      fragmentos[:definiciones] = partida.criptico.definiciones if partida.pistas_usadas >= 2
      if partida.pistas_usadas >= 3
        fragmentos[:indicadores] = partida.criptico.indicadores
        fragmentos[:material] = partida.criptico.material
      end

      fragmentos.flat_map do |tipo, textos|
        textos.reject(&:blank?).flat_map do |texto|
          partida.criptico.enunciado.to_enum(:scan, Regexp.new(Regexp.escape(texto), Regexp::IGNORECASE)).map do
            coincidencia = Regexp.last_match
            [ coincidencia.begin(0), coincidencia.end(0), tipo ]
          end
        end
      end
    end
end
