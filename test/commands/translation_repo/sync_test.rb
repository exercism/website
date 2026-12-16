require "test_helper"

class TranslationRepo::SyncTest < ActiveSupport::TestCase
  setup do
    TranslationRepo.expire!
    @root = Pathname.new(Dir.mktmpdir)
    TranslationRepo.stubs(root: @root / "i18n")

    @upstream = Pathname.new(Dir.mktmpdir)
    git!("init", "-q", "-b", "main")
    write!("locales.json", "{}")
    write!("locales/hu/website/backend.json", { a: "hu" }.to_json)
    write!("locales/nl/website/backend.json", { a: "nl" }.to_json)
    write!("locales/de/website/backend.json", { a: "de" }.to_json)
    commit!("one")
  end

  teardown do
    TranslationRepo.expire!
    TranslationRepo.unstub(:root)
    FileUtils.rm_rf(@root)
    FileUtils.rm_rf(@upstream)
  end

  test "clones shallow, on main, with every locale" do
    assert sync!

    assert_equal head, TranslationRepo.version
    assert_equal_arrays ALL_LOCALES, checked_out
    assert File.exist?(TranslationRepo.root / ".git" / "shallow")
    assert_equal "1", `git -C #{TranslationRepo.root} rev-list --count HEAD`.strip
  end

  test "pulls what was pushed, including a locale that is not served yet" do
    sync!

    write!("locales/hu/website/backend.json", { a: "hu2" }.to_json)
    write!("locales/ar/website/backend.json", { a: "ar" }.to_json)
    commit!("two")
    sync!

    assert_equal head, TranslationRepo.version
    assert_equal_arrays ALL_LOCALES + %w[locales/ar/website/backend.json], checked_out
    assert_equal({ "a" => "hu2" }, JSON.parse(File.read(TranslationRepo.backend_catalog_path(:hu))))
  end

  test "whichever locales are served, the checkout is not narrowed" do
    sync!
    with_available_locales(:hu) { sync! }

    assert_equal_arrays ALL_LOCALES, checked_out
  end

  test "a second sync skips while the first holds the lock" do
    sync!
    before = head

    write!("locales/hu/website/backend.json", { a: "hu2" }.to_json)
    commit!("two")

    File.open(TranslationRepo.root.dirname / "i18n.lock", File::RDWR | File::CREAT) do |lock|
      lock.flock(File::LOCK_EX)
      refute sync!
      assert_equal before, TranslationRepo.version
    end

    assert sync!
    TranslationRepo.expire!
    assert_equal head, TranslationRepo.version
  end

  test "pulls past lock files that nothing has written to for over ten minutes" do
    sync!

    write!("locales/hu/website/backend.json", { a: "hu2" }.to_json)
    commit!("two")
    abandoned = 11.minutes.ago.to_time
    %w[ORIG_HEAD.lock index.lock shallow.lock refs/heads/main.lock].each { |lock| touch_lock!(lock, abandoned) }

    assert sync!

    TranslationRepo.expire!
    assert_equal head, TranslationRepo.version
    assert_equal({ "a" => "hu2" }, JSON.parse(File.read(TranslationRepo.backend_catalog_path(:hu))))
  end

  test "leaves a recent lock file alone, as its git process may still be running" do
    sync!
    before = TranslationRepo.version

    write!("locales/hu/website/backend.json", { a: "hu2" }.to_json)
    commit!("two")
    touch_lock!("ORIG_HEAD.lock", 9.minutes.ago.to_time)

    assert_raises(RuntimeError) { sync! }

    assert File.exist?(TranslationRepo.root / ".git" / "ORIG_HEAD.lock")
    TranslationRepo.expire!
    assert_equal before, TranslationRepo.version
  end

  test "finishes a pull that was killed after writing some of the new files" do
    sync!
    before = TranslationRepo.version

    write!("locales/hu/website/backend.json", { a: "hu2" }.to_json)
    write!("locales/ar/website/backend.json", { a: "ar" }.to_json)
    commit!("two")
    write_checkout!("locales/hu/website/backend.json", { a: "hu2" }.to_json)
    write_checkout!("locales/ar/website/backend.json", { a: "ar" }.to_json)
    TranslationRepo.expire!
    assert_equal before, TranslationRepo.version

    assert sync!

    TranslationRepo.expire!
    assert_equal head, TranslationRepo.version
    assert_equal({ "a" => "hu2" }, JSON.parse(File.read(TranslationRepo.backend_catalog_path(:hu))))
    assert_equal({ "a" => "ar" }, JSON.parse(File.read(TranslationRepo.backend_catalog_path(:ar))))
  end

  test "replaces partly written files with what was pushed" do
    sync!

    write!("locales/hu/website/backend.json", { a: "hu2" }.to_json)
    write!("locales/ar/website/backend.json", { a: "ar" }.to_json)
    commit!("two")
    write_checkout!("locales/hu/website/backend.json", '{"a": "h')
    write_checkout!("locales/ar/website/backend.json", '{"a"')

    assert sync!

    TranslationRepo.expire!
    assert_equal head, TranslationRepo.version
    assert_equal({ "a" => "hu2" }, JSON.parse(File.read(TranslationRepo.backend_catalog_path(:hu))))
    assert_equal({ "a" => "ar" }, JSON.parse(File.read(TranslationRepo.backend_catalog_path(:ar))))
  end

  test "leaves files that the pull does not touch alone" do
    sync!

    write!("locales/hu/website/backend.json", { a: "hu2" }.to_json)
    commit!("two")
    write_checkout!("locales/hu/website/backend.json", "partial")
    write_checkout!("locales/nl/website/backend.json", "edited")
    write_checkout!("stray.txt", "stray")

    assert sync!

    assert_equal({ "a" => "hu2" }, JSON.parse(File.read(TranslationRepo.backend_catalog_path(:hu))))
    assert_equal "edited", File.read(TranslationRepo.backend_catalog_path(:nl))
    assert_equal "stray", File.read(TranslationRepo.root / "stray.txt")
  end

  ALL_LOCALES = %w[
    locales.json
    locales/de/website/backend.json
    locales/hu/website/backend.json
    locales/nl/website/backend.json
  ].freeze
  private_constant :ALL_LOCALES

  private
  def touch_lock!(lock, mtime)
    file = TranslationRepo.root / ".git" / lock
    FileUtils.touch(file)
    File.utime(mtime, mtime, file)
  end

  def sync! = TranslationRepo::Sync.(url: "file://#{@upstream}")

  def git!(*args) = system("git", *args, chdir: @upstream.to_s, exception: true, out: File::NULL, err: File::NULL)

  def write!(path, text)
    file = @upstream / path
    FileUtils.mkdir_p(file.dirname)
    File.write(file, text)
  end

  def write_checkout!(path, text)
    file = TranslationRepo.root / path
    FileUtils.mkdir_p(file.dirname)
    File.write(file, text)
  end

  def commit!(message)
    git!("add", "-A")
    git!("-c", "user.name=test", "-c", "user.email=test@exercism.org", "commit", "-q", "-m", message)
  end

  def head = `git -C #{@upstream} rev-parse HEAD`.strip

  def checked_out
    Dir.chdir(TranslationRepo.root) { Dir.glob("{locales.json,locales/**/*}").select { |f| File.file?(f) } }
  end
end
