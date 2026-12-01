require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]

  def teardown
    # Chrome rechaza el borrado del origen "*" de Capybara 3.40. Cerrar el navegador descarta la sesión.
    page.driver.quit
    super
  end
end
