require "base64"
require "time"

module ActivityPub
  module HttpSignature
    MAX_CLOCK_SKEW = 5.minutes
    POST_HEADERS = %w[(request-target) host date digest].freeze
    GET_HEADERS = %w[(request-target) host date].freeze

    module_function

    def sign!(request, user)
      request["Date"] = Time.now.httpdate
      fields = GET_HEADERS
      if request.body
        request["Digest"] = digest(request.body)
        fields = POST_HEADERS
      end
      message = signing_string(fields, request.method, request.path, request.to_hash.transform_values(&:first))
      signature = Base64.strict_encode64(user.activity_pub_key.sign("SHA256", message))
      request["Signature"] = %(keyId="#{Documents.key_id(user)}",algorithm="rsa-sha256",headers="#{fields.join(" ")}",signature="#{signature}")
    end

    def verified?(request, body)
      signature = parse(request.headers["Signature"].to_s)
      return false unless signature && [ nil, "rsa-sha256", "hs2019" ].include?(signature["algorithm"])

      fields = signature.fetch("headers").split
      return false unless (POST_HEADERS - fields).empty? && fields == fields.uniq
      return false unless (Time.httpdate(request.headers["Date"].to_s) - Time.now).abs <= MAX_CLOCK_SKEW

      actual_digest = request.headers["Digest"].to_s
      return false unless ActiveSupport::SecurityUtils.secure_compare(actual_digest.sub(/\Asha-256=/i, "SHA-256="), digest(body))

      values = fields.index_with { |name| request.headers[name] }
      values["host"] = Documents.authority
      message = signing_string(fields, request.request_method, request.original_fullpath, values)
      return false unless message

      encoded = Base64.strict_decode64(signature.fetch("signature"))
      key = yield(signature.fetch("keyId"))
      key.is_a?(OpenSSL::PKey::RSA) && key.n.num_bits >= 2048 && key.verify("SHA256", encoded, message)
    rescue ArgumentError, KeyError, OpenSSL::PKey::PKeyError
      false
    end

    def parse(header)
      return if header.bytesize > 8192

      parts = header.scan(/\s*([a-zA-Z][a-zA-Z0-9_-]*)="([^"\r\n]*)"\s*(?:,|\z)/)
      return if parts.empty? || parts.map(&:first).uniq.length != parts.length
      return unless /\A(?:\s*[a-zA-Z][a-zA-Z0-9_-]*="[^"\r\n]*"\s*,)*\s*[a-zA-Z][a-zA-Z0-9_-]*="[^"\r\n]*"\s*\z/.match?(header)

      parts.to_h
    end

    def digest(body)
      "SHA-256=#{Base64.strict_encode64(OpenSSL::Digest::SHA256.digest(body))}"
    end

    def signing_string(fields, method, target, headers)
      values = headers.merge("(request-target)" => "#{method.downcase} #{target}")
      return unless fields.all? { |field| values[field].present? }

      fields.map { |field| "#{field}: #{values.fetch(field)}" }.join("\n")
    end
  end
end
