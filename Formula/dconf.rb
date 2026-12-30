class Dconf < Formula
  desc "Simple key/value storage system for GNOME settings"
  homepage "https://gitlab.gnome.org/GNOME/dconf"
  url "https://download.gnome.org/sources/dconf/0.40/dconf-0.40.0.tar.xz"
  sha256 "cf7f22a4c9200421d8d3325c5c1b8b93a36843650c9f95d6451e20f0bcb24533"
  license "LGPL-2.1-or-later"

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "dbus"
  depends_on "glib"

  def install
    system "meson", "setup", "build",
           "-Dman=false",
           "-Dbash_completion=false",
           "-Dvapi=false",
           "-Dgtk_doc=false",
           *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"

    # Keep the D-Bus activation path stable across version upgrades.
    service = share/"dbus-1/services/ca.desrt.dconf.service"
    inreplace service, prefix.to_s, opt_prefix.to_s if service.exist?
  end

  test do
    assert_match "Usage:", shell_output("#{bin}/dconf help")
  end
end
