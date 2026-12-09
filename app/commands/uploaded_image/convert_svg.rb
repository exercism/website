# Draws an SVG as a PNG, 1200 pixels wide and at most 2400 tall, keeping its
# shape. An SVG can be drawn at any size, so a small icon still comes out sharp.
#
# librsvg is one of the libvips loaders that Active Storage blocks in the Rails
# process, so the drawing happens in an rsvg-convert child process. The SVG
# goes in on stdin, which gives librsvg no file to resolve references against.
# librsvg then loads only data: URLs, and ignores images, XIncludes and
# stylesheets that point at files or web addresses. It never reads from the
# network, and it refuses external XML entities.
#
# Raises InvalidSVGError if rsvg-convert can't draw the data, and
# SVGTooComplexError if drawing it takes longer than TIMEOUT or the PNG would be
# bigger than an upload may be. In both cases, the child process is killed.
class UploadedImage::ConvertSVG
  include Mandate

  initialize_with :svg

  def call
    Open3.popen2(*COMMAND, err: File::NULL) do |stdin, stdout, process|
      stdin.binmode
      writer = Thread.new { write_svg(stdin) }
      png = read_png(stdout, process)
      raise InvalidSVGError unless process.value.success? && png.start_with?(PNG_SIGNATURE)

      png
    ensure
      kill(process)
      writer&.join
    end
  end

  private
  def write_svg(stdin)
    stdin.write(svg)
  rescue IOError, SystemCallError
    # rsvg-convert stopped reading, because it failed or was killed.
    nil
  ensure
    stdin.close
  end

  def read_png(stdout, process)
    deadline = now + TIMEOUT
    png = String.new(encoding: Encoding::BINARY)
    loop do
      remaining = deadline - now
      raise SVGTooComplexError if remaining <= 0 || IO.select([stdout], nil, nil, remaining).nil?

      chunk = stdout.read_nonblock(CHUNK_SIZE, exception: false)
      next if chunk == :wait_readable
      break if chunk.nil?

      png << chunk
      raise SVGTooComplexError if png.bytesize > UploadedImage::MAX_SIZE
    end

    # rsvg-convert has closed its output, so it should exit straight away.
    raise SVGTooComplexError unless process.join([deadline - now, 1].max)

    png
  end

  def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)

  def kill(process)
    Process.kill(:KILL, process.pid) if process.alive?
  rescue Errno::ESRCH
    nil
  end

  COMMAND = %w[rsvg-convert --width 1200 --height 2400 --keep-aspect-ratio --format png -].freeze
  TIMEOUT = 10
  CHUNK_SIZE = 64.kilobytes
  PNG_SIGNATURE = "\x89PNG\r\n\x1A\n".b.freeze
  private_constant :COMMAND, :TIMEOUT, :CHUNK_SIZE, :PNG_SIGNATURE
end
