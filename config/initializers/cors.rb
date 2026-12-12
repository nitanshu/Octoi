# frozen_string_literal: true

Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    if Rails.env.test?
      origins %r{\Ahttp://(localhost|127\.0\.0\.1)(:\d+)?\z}
    else
      origins ENV.fetch("FRONTEND_ORIGIN", "http://localhost:5173")
    end

    resource "/api/*",
             headers: :any,
             methods: %i[get post put patch delete options head]
  end
end
