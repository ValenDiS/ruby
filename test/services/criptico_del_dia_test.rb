require "test_helper"

class CripticoDelDiaTest < ActiveSupport::TestCase
  setup do
    travel_to Time.zone.local(2026, 11, 20, 12)
    @elegibles = [ cripticos(:toro) ]
    2.times do |numero|
      criptico = cripticos(:toro).dup
      criptico.update!(id_fuente: "cr-dia-#{numero}")
      @elegibles << criptico
    end
  end

  test "la misma fecha da siempre el mismo críptico" do
    fecha = Date.new(2026, 11, 20)

    assert_equal CripticoDelDia.new(fecha).criptico, CripticoDelDia.new(fecha).criptico
  end

  test "días seguidos recorren todos los elegibles" do
    elegidos = (0..2).map { |dias| CripticoDelDia.new(Date.new(2026, 11, 20) + dias).criptico }

    assert_equal @elegibles.sort_by(&:id), elegidos.sort_by(&:id)
  end

  test "solo elige entre los elegibles que se pueden jugar" do
    @elegibles.drop(1).each { |criptico| criptico.update!(elegible_dia: false) }

    3.times do |dias|
      assert_equal cripticos(:toro), CripticoDelDia.new(Date.new(2026, 11, 20) + dias).criptico
    end
  end

  test "sin elegibles no hay críptico del día" do
    Criptico.update_all(elegible_dia: false)

    assert_nil CripticoDelDia.new.criptico
    assert_not CripticoDelDia.new.es?(cripticos(:mate))
  end

  test "es? dice si un críptico es el del día" do
    del_dia = CripticoDelDia.new(Date.new(2026, 11, 20))
    otro = (@elegibles - [ del_dia.criptico ]).first

    assert del_dia.es?(del_dia.criptico)
    assert_not del_dia.es?(otro)
  end

  test "se guarda la elección y no cambia aunque el admin cambie los elegibles ese día" do
    fecha = Date.new(2026, 11, 20)
    elegido = CripticoDelDia.new(fecha).criptico
    assert_equal elegido, EleccionDelDia.find_by!(fecha: fecha).criptico

    @elegibles.each { |criptico| criptico.update!(elegible_dia: criptico == elegido) }
    otro = cripticos(:mate).dup
    otro.update!(id_fuente: "cr-dia-nuevo", elegible_dia: true)

    assert_equal elegido, CripticoDelDia.new(fecha).criptico
  end

  test "si desmarcan el de hoy, igual sigue siendo el de hoy" do
    fecha = Date.new(2026, 11, 20)
    elegido = CripticoDelDia.new(fecha).criptico
    elegido.update!(elegible_dia: false)

    assert_equal elegido, CripticoDelDia.new(fecha).criptico
  end

  test "si desactivan el de hoy, se elige otro jugable" do
    fecha = Date.new(2026, 11, 20)
    elegido = CripticoDelDia.new(fecha).criptico
    elegido.update!(activo: false)

    nuevo = CripticoDelDia.new(fecha).criptico
    assert_not_equal elegido, nuevo
    assert nuevo.jugable?
    assert_equal nuevo, EleccionDelDia.find_by!(fecha: fecha).criptico
  end

  test "una fecha pasada conserva su elección aunque el críptico deje de ser jugable" do
    fecha = Date.current
    elegido = CripticoDelDia.new(fecha).criptico
    eleccion = EleccionDelDia.find_by!(fecha: fecha)
    original = eleccion.attributes
    travel 1.day

    %i[activo en_fuente].each do |campo|
      elegido.update!(campo => false)

      assert_equal elegido, CripticoDelDia.new(fecha).criptico
      assert_equal original, eleccion.reload.attributes

      elegido.update!(campo => true)
    end
  end

  test "sin elegibles no guarda nada" do
    Criptico.update_all(elegible_dia: false)

    assert_no_difference "EleccionDelDia.count" do
      assert_nil CripticoDelDia.new.criptico
    end
  end
end
