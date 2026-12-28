require "test_helper"
require "socket"

# These talk to a throwaway server on this machine, so the request really is made and read.
class Notifications::HttpTest < ActiveSupport::TestCase
  test "posts JSON and reads a JSON reply" do
    seen = serve(status: 200, body: '{"id":"abc"}') do |url|
      response = Notifications::Http.post(url, headers: { "Authorization" => "Bearer k" }, json: { to: [ "a@example.com" ] })

      assert_equal 200, response.status
      assert_equal "abc", response.json["id"]
    end

    assert_equal "application/json", seen[:headers]["content-type"]
    assert_equal "Bearer k", seen[:headers]["authorization"]
    assert_equal({ "to" => [ "a@example.com" ] }, JSON.parse(seen[:body]))
  end

  test "posts a form" do
    seen = serve(status: 201, body: "{}") do |url|
      Notifications::Http.post(url, headers: { "apiKey" => "k" }, form: { "to" => "+254712345678", "message" => "Hi there" })
    end

    assert_match %r{application/x-www-form-urlencoded}, seen[:headers]["content-type"]
    assert_equal "k", seen[:headers]["apikey"]
    assert_equal({ "to" => "+254712345678", "message" => "Hi there" }, URI.decode_www_form(seen[:body]).to_h)
  end

  test "returns an error status instead of raising" do
    serve(status: 503, body: "busy") do |url|
      response = Notifications::Http.post(url, json: {})

      assert_equal 503, response.status
      assert_equal "busy", response.body
      assert_equal({}, response.json)
    end
  end

  test "treats a reply that is not JSON as having no fields" do
    serve(status: 200, body: "<html>") do |url|
      assert_equal({}, Notifications::Http.post(url, json: {}).json)
    end
  end

  test "reads the body as UTF-8 even when a byte in it is not valid" do
    serve(status: 200, body: "caf\u00E9 ok ".b + "\xFF".b) do |url|
      body = Notifications::Http.post(url, json: {}).body

      assert_equal Encoding::UTF_8, body.encoding
      assert_predicate body, :valid_encoding?
      assert_includes body, "caf\u00E9 ok"
    end
  end

  test "raises a network error when the reply is not HTTP at all" do
    serve(raw: "this is not http\r\n\r\n") do |url|
      assert_raises(Notifications::Http::NetworkError) { Notifications::Http.post(url, json: {}) }
    end
  end

  test "raises a network error when nothing is listening" do
    server = TCPServer.new("127.0.0.1", 0)
    port = server.addr[1]
    server.close

    assert_raises(Notifications::Http::NetworkError) do
      Notifications::Http.post("http://127.0.0.1:#{port}/", json: {})
    end
  end

  test "raises a network error when the server is too slow" do
    serve(status: 200, body: "{}", delay: 1) do |url|
      assert_raises(Notifications::Http::NetworkError) do
        Notifications::Http.post(url, json: {}, timeout: 0.2)
      end
    end
  end

  private

  # Answers one request, then hands back what it received.
  def serve(status: 200, body: "", delay: 0, raw: nil)
    server = TCPServer.new("127.0.0.1", 0)
    seen = {}

    thread = Thread.new do
      client = server.accept
      client.gets
      seen[:headers] = {}
      while (line = client.gets) && line != "\r\n"
        name, value = line.chomp.split(": ", 2)
        seen[:headers][name.downcase] = value
      end
      seen[:body] = client.read(seen[:headers]["content-length"].to_i)
      sleep delay
      client.write raw || ("HTTP/1.1 #{status} Reply\r\nContent-Type: application/json\r\n" \
                           "Content-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}")
      client.close
    rescue IOError, SystemCallError
      nil
    end

    yield "http://127.0.0.1:#{server.addr[1]}/send"
    thread.join(2)
    seen
  ensure
    thread&.kill
    server&.close
  end
end
