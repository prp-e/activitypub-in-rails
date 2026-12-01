require "ssrf_filter"
require "timeout"

module ActivityPub
  module Transport
    class Error < StandardError; end

    MAX_RESPONSE_BYTES = 256.kilobytes
    HTTP_OPTIONS = {
      scheme_whitelist: [ "https" ], max_redirects: 0, allow_unfollowed_redirects: true,
      http_options: { open_timeout: 4, read_timeout: 5, write_timeout: 5, max_retries: 0, proxy_from_env: false }
    }.freeze

    module_function

    def https_uri(value)
      return unless value.is_a?(String) && value.bytesize <= 1000

      uri = URI.parse(value)
      uri if uri.is_a?(URI::HTTPS) && uri.hostname.present? && uri.port == 443 && uri.userinfo.nil?
    rescue URI::InvalidURIError
      nil
    end

    def actor(user, actor_id)
      raw = request(:get, actor_id, user)
      document = JSON.parse(raw)
      raise Error, "Remote actor ID does not match" unless document.is_a?(Hash) && document["id"] == actor_id
      document
    rescue JSON::ParserError
      raise Error, "Remote actor returned invalid JSON"
    end

    def deliver(user, inbox, document)
      request(:post, inbox, user, document.to_json)
    end

    def request(method, url, user, body = nil)
      uri = https_uri(url)
      raise Error, "Remote URL must be HTTPS" if uri.nil? || uri.fragment

      headers = { "Accept" => Documents::LD_MEDIA_TYPE, "Accept-Encoding" => "identity" }
      headers["Content-Type"] = Documents::LD_MEDIA_TYPE if body
      options = HTTP_OPTIONS.merge(headers: headers, body: body,
        request_proc: ->(request) { HttpSignature.sign!(request, user) })
      payload = +""
      response = Timeout.timeout(10) do
        SsrfFilter.public_send(method, uri, options) do |result|
          raise Error, "Remote HTTP #{result.code}" unless result.is_a?(Net::HTTPSuccess)
          result.read_body do |chunk|
            raise Error, "Remote response is too large" if payload.bytesize + chunk.bytesize > MAX_RESPONSE_BYTES

            payload << chunk
          end
        end
      end
      raise Error, "Remote HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      payload
    rescue SsrfFilter::Error, SocketError, IOError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError => error
      raise Error, "Remote request failed (#{error.class})"
    end
  end
end
