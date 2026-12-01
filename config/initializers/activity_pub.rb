require "uri"

origin = URI.parse(ENV.fetch("ACTIVITYPUB_ORIGIN") do
  Rails.env.test? ? "https://example.test" : "http://localhost:3000"
end)

local_http = !Rails.env.production? && origin.scheme == "http" && origin.host == "localhost"
unless (origin.scheme == "https" || local_http) && origin.host.present? &&
    origin.userinfo.nil? && origin.query.nil? && origin.fragment.nil? && [ "", "/" ].include?(origin.path)
  raise ArgumentError, "ACTIVITYPUB_ORIGIN must be an HTTPS origin (without a path)"
end

origin.path = ""
Rails.application.config.x.activity_pub_origin = origin.freeze
if ENV["ACTIVITYPUB_ORIGIN"].present?
  Rails.application.config.hosts << origin.host
  Rails.application.config.action_mailer.default_url_options = {
    host: origin.host, protocol: origin.scheme, port: origin.port
  }
end
