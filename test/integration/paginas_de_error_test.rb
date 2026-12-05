require "test_helper"

# Las páginas de error son HTML estático en public/: se revisan los archivos.
class PaginasDeErrorTest < ActiveSupport::TestCase
  PAGINAS = %w[400 404 406-unsupported-browser 422 500].freeze

  PAGINAS.each do |pagina|
    test "la página de error #{pagina} está en español" do
      html = Rails.public_path.join("#{pagina}.html").read

      assert_includes html, '<html lang="es">'
      assert_includes html, '<meta charset="utf-8">'
      assert_no_match(/application owner|went wrong|doesn't exist|not supported|was rejected|client error/i, html)
    end
  end
end
