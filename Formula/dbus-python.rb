class DbusPython < Formula
  desc "Python bindings for libdbus"
  homepage "https://www.freedesktop.org/wiki/Software/DBusBindings/"
  url "https://files.pythonhosted.org/packages/f3/cc/23f24bc7cbfec3a0ab508b7e11bc98837d77a91445d5f666a8545353a147/dbus_python-1.5.1.tar.gz"
  sha256 "57423cf87d09b7d084f420b55b737fe654c33339b06df77945620d97795c6ac4"
  license "MIT"

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "dbus"
  depends_on "glib"
  depends_on "python@3.14"

  def install
    python = formula_opt_bin("python@3.14")/"python3.14"
    site_packages = prefix/Language::Python.site_packages(python)
    system "meson", "setup", "build",
           "-Dpython=#{python}",
           "-Dpython.platlibdir=#{site_packages}",
           "-Dpython.purelibdir=#{site_packages}",
           "-Ddoc=disabled",
           "-Dtests=disabled",
           *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    python = formula_opt_bin("python@3.14")/"python3.14"
    system python, "-c", "import dbus; print(dbus.__version__)"
  end
end
