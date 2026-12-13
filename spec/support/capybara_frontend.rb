# frozen_string_literal: true

require "capybara/rspec"
require "net/http"
require "selenium-webdriver"
require "socket"

module CapybaraChromeResetCompat
  def reset!
    return unless @browser

    url = current_url
    unless url.nil? || url.start_with?("about:")
      execute_script("window.localStorage.clear(); window.sessionStorage.clear();")
    end
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError => e
    raise unless e.message.include?("* is not a valid URL")

    delete_all_cookies
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeResetCompat)

Capybara.register_driver :chrome_headless do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  options.add_argument("--headless=new")
  options.add_argument("--no-sandbox")
  options.add_argument("--disable-dev-shm-usage")
  options.add_argument("--window-size=1400,900")

  Capybara::Selenium::Driver.new(app, browser: :chrome, options: options)
end

Capybara.server = :puma, { Silent: true }
Capybara.default_max_wait_time = 5
Capybara.enable_aria_label = true

module CapybaraFrontendHelper
  FRONTEND_ROOT = File.expand_path("../../../octoi-frontend", __dir__)

  def self.ensure_vite_server!(api_url:)
    return @frontend_url if @frontend_url && @api_url == api_url

    stop_vite_server!
    @api_url = api_url
    @vite_pid, @frontend_url = start_vite_server!(api_url: api_url)
    @frontend_url
  end

  def self.start_vite_server!(api_url:)
    raise "Frontend directory not found at #{FRONTEND_ROOT}" unless Dir.exist?(FRONTEND_ROOT)

    port = find_free_port
    vite_bin = File.join(FRONTEND_ROOT, "node_modules/.bin/vite")
    config_path = File.expand_path("vite.test.config.mjs", __dir__)

    env = {
      "OCTOI_FRONTEND_ROOT" => FRONTEND_ROOT,
      "OCTOI_TEST_API_URL" => api_url
    }

    pid = Process.spawn(
      env,
      vite_bin,
      "--config", config_path,
      "--port", port.to_s,
      "--strictPort",
      chdir: FRONTEND_ROOT,
      out: File::NULL,
      err: File::NULL
    )

    wait_until_ready!("http://127.0.0.1:#{port}/", pid)
    [ pid, "http://127.0.0.1:#{port}" ]
  end

  def self.stop_vite_server!
    return unless @vite_pid

    Process.kill("TERM", @vite_pid)
    Process.wait(@vite_pid)
  rescue Errno::ESRCH, Errno::ECHILD
    nil
  ensure
    @vite_pid = nil
    @frontend_url = nil
    @api_url = nil
  end

  def self.find_free_port
    server = TCPServer.new("127.0.0.1", 0)
    server.addr[1]
  ensure
    server&.close
  end

  def self.wait_until_ready!(url, pid, timeout: 15)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
    uri = URI(url)

    loop do
      if Process.waitpid(pid, Process::WNOHANG)
        raise "Vite test server exited prematurely before becoming ready"
      end

      begin
        res = Net::HTTP.get_response(uri)
        return if res.is_a?(Net::HTTPSuccess)
      rescue Errno::ECONNREFUSED, Errno::EADDRNOTAVAIL
        # Still starting
      end

      raise "Timed out waiting for Vite test server at #{url}" if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

      sleep 0.1
    end
  end
end

RSpec.configure do |config|
  config.before(:each, type: :system) do
    WebMock.disable_net_connect!(allow_localhost: true) if defined?(WebMock)
    driven_by :chrome_headless
  end

  config.after(:suite) do
    CapybaraFrontendHelper.stop_vite_server!
  end
end
