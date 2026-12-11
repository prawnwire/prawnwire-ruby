# frozen_string_literal: true

require 'base64'
require 'json'
require 'socket'
require 'uri'

# A small HTTP/1.1 server on 127.0.0.1 and a free port. It is armed with the request it must receive and the answer
# it gives; a request that differs is answered with 599 and recorded as a mismatch.
class MockServer
  def initialize
    @listener = TCPServer.new('127.0.0.1', 0)
    @lock = Mutex.new
    @held = []
    @expected = nil
    @answer = nil
    @count = 0
    @mismatches = []
    @acceptor = Thread.new { accept_loop }
  end

  def base_url
    "http://127.0.0.1:#{@listener.addr[1]}/v1"
  end

  def arm(request, answer)
    @lock.synchronize do
      release_held
      @expected = request
      @answer = answer
      @count = 0
      @mismatches = []
    end
  end

  def count
    @lock.synchronize { @count }
  end

  def mismatches
    @lock.synchronize { @mismatches.dup }
  end

  def close
    @listener.close
    @acceptor.join
    @lock.synchronize { release_held }
  end

  private

  def release_held
    @held.each { |socket| socket.close unless socket.closed? }
    @held.clear
  end

  def accept_loop
    loop { Thread.new(@listener.accept) { |socket| serve(socket) } }
  rescue IOError, Errno::EBADF
    nil
  end

  def serve(socket)
    request = read_request(socket)
    return socket.close if request.nil?

    answer, mismatch = @lock.synchronize { judge(request) }
    case answer['behavior']
    when 'hang' then @lock.synchronize { @held << socket }
    when 'closeConnection' then socket.close
    else
      write_answer(socket, answer, mismatch)
      socket.close
    end
  rescue IOError, SystemCallError
    socket.close unless socket.closed?
  end

  def read_request(socket)
    line = socket.gets("\r\n")
    return nil if line.nil?

    method, target, = line.split(' ', 3)
    headers = {}
    while (header = socket.gets("\r\n")) && header != "\r\n"
      name, value = header.split(':', 2)
      headers[name.downcase] = value.strip
    end
    length = headers.fetch('content-length', '0').to_i
    { method: method, target: target, headers: headers, body: length.positive? ? socket.read(length) : '' }
  end

  def judge(request)
    @count += 1
    reason = @expected.nil? ? 'no case armed' : difference(request)
    return [@answer, nil] if reason.nil?

    @mismatches << reason
    [{ 'status' => 599, 'body' => { 'mismatch' => reason } }, reason]
  end

  def difference(request)
    path, query = request[:target].split('?', 2)
    check_line(request, path) || check_query(query.to_s) || check_headers(request[:headers]) ||
      check_body(request)
  end

  def check_line(request, path)
    return "method #{request[:method]}, expected #{@expected['method']}" unless request[:method] == @expected['method']

    expected = "/v1#{@expected['path']}"
    "path #{path}, expected #{expected}" unless path == expected
  end

  def check_query(query)
    pairs = URI.decode_www_form(query)
    actual = pairs.to_h
    return "query #{query} repeats a key" if actual.size != pairs.size

    wanted = @expected.fetch('query', {})
    matches = @expected.fetch('queryMatches', {})
    unless actual.keys.sort == (wanted.keys + matches.keys).sort
      return "query #{actual}, expected #{wanted} and #{matches}"
    end

    wrong = wanted.reject { |key, value| actual[key] == value }
    return "query #{actual}, expected #{wanted}" unless wrong.empty?

    bad = matches.reject { |key, pattern| actual[key].match?(Regexp.new(pattern)) }
    "query #{actual} does not match #{bad}" unless bad.empty?
  end

  def check_headers(headers)
    @expected.fetch('headers', {}).each do |name, value|
      actual = headers[name.downcase]
      same = actual == value || (name.casecmp?('content-type') && actual.to_s.start_with?("#{value};"))
      return "header #{name} is #{actual.inspect}, expected #{value}" unless same
    end
    @expected.fetch('headersMatch', {}).each do |name, pattern|
      return "header #{name} is #{headers[name.downcase].inspect}, expected /#{pattern}/" unless
        headers[name.downcase].to_s.match?(Regexp.new(pattern))
    end
    nil
  end

  def check_body(request)
    unless @expected.key?('body')
      return "unexpected body #{request[:body]}" unless request[:body].empty?
      return 'content-type sent without a body' if request[:headers].key?('content-type')

      return nil
    end
    actual = JSON.parse(request[:body])
    "body #{request[:body]}, expected #{JSON.generate(@expected['body'])}" unless actual == @expected['body']
  rescue JSON::ParserError
    "body is not JSON: #{request[:body]}"
  end

  def write_answer(socket, answer, _mismatch)
    body = if answer.key?('body') then JSON.generate(answer['body'])
           elsif answer.key?('bodyText') then answer['bodyText']
           elsif answer.key?('bodyBase64') then Base64.decode64(answer['bodyBase64'])
           else ''
           end.b
    head = "HTTP/1.1 #{answer['status']} Status\r\n"
    answer.fetch('headers', {}).each { |name, value| head << "#{name}: #{value}\r\n" }
    head << "content-length: #{body.bytesize}\r\nconnection: close\r\n\r\n"
    socket.write(head.b + body)
  end
end
