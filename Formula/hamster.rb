class Hamster < Formula
  include Language::Python::Virtualenv

  desc "Time tracking application"
  homepage "https://github.com/projecthamster/hamster"
  url "https://github.com/projecthamster/hamster/archive/refs/tags/v3.1-rc1.tar.gz"
  sha256 "f8401194d4613d40b43be4993ef37b31183854b710eb286ed24b8af385c55fb3"
  license all_of: ["GPL-3.0-or-later", "CC-BY-SA-3.0"]

  # This is a draft tap formula. Homebrew/core currently lacks dbus-python
  # and dconf, so the tap carries temporary formulae for those dependencies.
  depends_on "gettext" => :build
  depends_on "intltool" => :build
  depends_on "itstool" => :build
  depends_on "adwaita-icon-theme"
  depends_on "dbus"
  depends_on "dbus-python"
  depends_on "dconf"
  depends_on "gtk4"
  depends_on "py3cairo"
  depends_on "pygobject3"
  depends_on "python@3.14"

  def install
    ENV.prepend_path "PATH", formula_opt_bin("gettext")
    ENV.prepend_path "PATH", formula_opt_bin("intltool")
    ENV.prepend_path "PATH", formula_opt_bin("itstool")

    venv = virtualenv_create(libexec, "python3.14")

    # Upstream wscript shells out to a literal `python3`; use the configured
    # interpreter instead so the build and install use the same Python.
    inreplace "wscript" do |s|
      s.gsub!(/^import subprocess$/, "import subprocess\nimport sys")
      s.gsub!('["python3", "src/hamster/version.py"]',
              '[sys.executable, "src/hamster/version.py"]')
    end

    pyver = Language::Python.major_minor_version("python3.14")
    site_packages = libexec/"lib/python#{pyver}/site-packages"

    system({ "PYTHONDIR" => site_packages, "PYTHONARCHDIR" => site_packages },
           venv.python, "./waf", "configure",
           "--prefix=#{prefix}",
           "--skip-gsettings",
           "--skip-icon-cache-update")
    system venv.python, "./waf", "build", "--verbose"
    system venv.python, "./waf", "install"

    # Point installed scripts at the virtualenv Python.
    inreplace [
      bin/"hamster",
      libexec/"hamster/hamster-service",
      libexec/"hamster/hamster-windows-service",
    ], "#!/usr/bin/env python3", "#!#{libexec}/bin/python"

    # Install the schema for Homebrew's post-install schema compilation.
    (share/"glib-2.0/schemas").install "data/org.gnome.hamster.gschema.xml"

    # Avoid baking versioned Cellar paths into generated files.
    inreplace site_packages/"hamster/defs.py", prefix.to_s, opt_prefix.to_s
    inreplace Dir[share/"dbus-1/services/*.service"], prefix.to_s, opt_prefix.to_s
    inreplace share/"applications/org.gnome.Hamster.GUI.desktop",
              prefix.to_s, opt_prefix.to_s
  end

  post_install_steps do
    compile_gsettings_schemas
    update_gtk_icon_cache
  end

  def caveats
    <<~EOS
      Hamster requires a running D-Bus session bus. Start the Homebrew D-Bus
      session bus with:

        brew services start dbus

      The Hamster D-Bus services are auto-activated when the CLI or GUI starts.
    EOS
  end

  test do
    bus = testpath/"bus"
    pid = fork do
      exec formula_opt_bin("dbus")/"dbus-daemon", "--session", "--nofork",
           "--nopidfile", "--address=unix:path=#{bus}"
    end
    begin
      sleep 0.1 until bus.exist?
      ENV["DBUS_SESSION_BUS_ADDRESS"] = "unix:path=#{bus}"
      ENV["XDG_DATA_HOME"] = (testpath/"data").to_s
      ENV["XDG_CONFIG_HOME"] = (testpath/"config").to_s
      ENV["XDG_CACHE_HOME"] = (testpath/"cache").to_s
      ENV["XDG_RUNTIME_DIR"] = (testpath/"run").to_s
      (testpath/"run").mkpath
      chmod 0700, testpath/"run"

      assert_match "Usage:", shell_output("#{bin}/hamster --help")
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
