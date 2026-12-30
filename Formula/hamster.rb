class Hamster < Formula
  include Language::Python::Virtualenv

  desc "Time tracking application"
  homepage "https://github.com/projecthamster/hamster"
  url "https://github.com/projecthamster/hamster/archive/refs/tags/v3.1-rc1.tar.gz"
  sha256 "b352d8f3991bdf5ba41393a0dba6d32aafe07ae91b5385c8fb556b345582b875"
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
    ENV.prepend_path "PATH", Formula["gettext"].opt_bin
    ENV.prepend_path "PATH", Formula["intltool"].opt_bin
    ENV.prepend_path "PATH", Formula["itstool"].opt_bin

    venv = virtualenv_create(libexec, "python3.14")

    # Upstream wscript shells out to a literal `python3`; use the configured
    # interpreter instead so the build and install use the same Python.
    inreplace "wscript" do |s|
      s.gsub!(/^import subprocess$/, "import subprocess\nimport sys")
      s.gsub!(/\["python3", "src\/hamster\/version\.py"\]/,
              '[sys.executable, "src/hamster/version.py"]')
    end

    pyver = Language::Python.major_minor_version("python3.14")
    site_packages = libexec/"lib/python#{pyver}/site-packages"

    system venv.python, "./waf", "configure",
           "--prefix=#{prefix}",
           "--pythondir=#{site_packages}",
           "--skip-gsettings",
           "--skip-icon-cache-update"
    system venv.python, "./waf", "build", "--verbose"
    system venv.python, "./waf", "install"

    # Point installed scripts at the virtualenv Python.
    inreplace [
      "#{prefix}/bin/hamster",
      "#{prefix}/libexec/hamster/hamster-service",
      "#{prefix}/libexec/hamster/hamster-windows-service",
    ], "#!/usr/bin/env python3", "#!#{libexec}/bin/python"

    # Install the schema for Homebrew's post-install schema compilation.
    (share/"glib-2.0/schemas").install "data/org.gnome.hamster.gschema.xml"

    # Avoid baking versioned Cellar paths into generated files.
    inreplace site_packages/"hamster/defs.py", prefix.to_s, opt_prefix.to_s
    inreplace Dir["#{prefix}/share/dbus-1/services/*.service"], prefix.to_s, opt_prefix.to_s
    inreplace "#{prefix}/share/applications/org.gnome.Hamster.GUI.desktop",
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
    assert_match "Usage:", shell_output("#{bin}/hamster --help")
  end
end
