require "test_helper"

class EleccionDelDiaTest < ActiveSupport::TestCase
  test "hay una sola elección por fecha, en el modelo y en la base" do
    EleccionDelDia.create!(fecha: Date.new(2026, 11, 20), criptico: cripticos(:toro))

    assert_not EleccionDelDia.new(fecha: Date.new(2026, 11, 20), criptico: cripticos(:mate)).valid?
    assert_raises(ActiveRecord::RecordNotUnique) do
      EleccionDelDia.new(fecha: Date.new(2026, 11, 20), criptico: cripticos(:mate)).save!(validate: false)
    end
  end

  test "la fecha y el críptico son obligatorios" do
    eleccion = EleccionDelDia.new

    assert_not eleccion.valid?
    assert_includes eleccion.errors.attribute_names, :fecha
    assert_includes eleccion.errors.attribute_names, :criptico
  end
end
