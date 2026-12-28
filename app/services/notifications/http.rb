require "net/http"
require "openssl"
require "json"

module Notifications
  # The one place we make outbound HTTP calls for alerts. Kept small and free of Rails so the
  # provider classes can be tested by replacing this.
  module Http
    # Short on purpose. Until alerts run on a proper queue they share the app's database
    # connections with web requests, and a slow provider should not hold one for long.
    OPEN_TIMEOUT = 3
    READ_TIMEOUT = 6

    # The request never got an answer: timeout, refused or dropped connection, TLS failure.
    class NetworkError < StandardError; end

    Response = Data.define(:status, :body) do
      def json
        parsed = JSON.parse(body)
        parsed.is_a?(Hash) ? parsed : {}
      rescue JSON::ParserError
        {}
      end
    end

    NETWORK_ERRORS = [
      Timeout::Error, SystemCallError, SocketError, IOError, OpenSSL::SSL::SSLError,
      Net::ProtocolError, Net::HTTPBadResponse, Net::HTTPHeaderSyntaxError
    ].freeze

    module_function

    # Send JSON with `json:` or form fields with `form:`.
    def post(url, headers: {}, json: nil, form: nil, timeout: READ_TIMEOUT)
      uri = URI.parse(url)
      request = Net::HTTP::Post.new(uri)
      headers.each { |name, value| request[name] = value }

      if json
        request["Content-Type"] = "application/json"
        request.body = JSON.generate(json)
      else
        request.set_form_data(form || {})
      end

      response = Net::HTTP.start(
        uri.host, uri.port,
        use_ssl: uri.scheme == "https",
        open_timeout: OPEN_TIMEOUT, read_timeout: timeout, write_timeout: timeout
      ) { |http| http.request(request) }

      Response.new(status: response.code.to_i, body: utf8(response.body))
    rescue *NETWORK_ERRORS => error
      raise NetworkError, "#{error.class}: #{error.message}"
    end

    # Net::HTTP hands the body back as raw bytes. Providers answer in UTF-8, and a stray byte
    # should not break the parsing of an otherwise readable answer.
    def utf8(body)
      body.to_s.dup.force_encoding(Encoding::UTF_8).scrub
    end
  end
end
