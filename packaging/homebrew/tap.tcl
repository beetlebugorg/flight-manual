# SPDX-License-Identifier: MIT
#
# Writes Formula/flight-manual.rb for a version into a checkout of the
# tap (beetlebugorg/homebrew-tap). It reads the SHA-256 of each archive
# from DIST/SHA256SUMS. The job homebrew of .github/workflows/release.yml
# runs it after the publish of a tag.
#
#   ztcl --allow file,channels --tclsh packaging/homebrew/tap.tcl VERSION DIST TAPDIR
#
# VERSION is the tag with no v, such as 1.0.0-alpha.1. DIST is the folder
# of the archives and SHA256SUMS.

if {[llength $argv] != 3} {
    puts stderr "usage: tap.tcl VERSION DIST TAPDIR"
    exit 2
}
lassign $argv version dist tap
set releases "https://github.com/beetlebugorg/flight-manual/releases/download/v$version"

# The SHA-256 of each archive, by its file name.
set f [open [file join $dist SHA256SUMS]]
set sums [dict create]
foreach line [split [read $f] \n] {
    if {[llength $line] == 2} { dict set sums [string trimleft [lindex $line 1] *] [lindex $line 0] }
}
close $f
set map [list @VERSION@ $version @RELEASES@ $releases]
foreach {key target} {AARCH64_MACOS aarch64-macos X86_64_MACOS x86_64-macos AARCH64_LINUX aarch64-linux X86_64_LINUX x86_64-linux} {
    set name flight-manual-$version-$target.tar.gz
    if {![dict exists $sums $name]} {
        puts stderr "tap.tcl: SHA256SUMS has no line for $name"
        exit 1
    }
    lappend map @SHA_$key@ [dict get $sums $name]
}

set formula {# The formula of Flight Manual. packaging/homebrew/tap.tcl of the
# flight-manual repository writes this file for each release.
class FlightManual < Formula
  desc "Docs site and PDF book from a folder of Markdown files"
  homepage "https://beetlebug.org/flight-manual/"
  version "@VERSION@"
  license "MIT"

  on_macos do
    on_arm do
      url "@RELEASES@/flight-manual-@VERSION@-aarch64-macos.tar.gz"
      sha256 "@SHA_AARCH64_MACOS@"
    end
    on_intel do
      url "@RELEASES@/flight-manual-@VERSION@-x86_64-macos.tar.gz"
      sha256 "@SHA_X86_64_MACOS@"
    end
  end

  on_linux do
    on_arm do
      url "@RELEASES@/flight-manual-@VERSION@-aarch64-linux.tar.gz"
      sha256 "@SHA_AARCH64_LINUX@"
    end
    on_intel do
      url "@RELEASES@/flight-manual-@VERSION@-x86_64-linux.tar.gz"
      sha256 "@SHA_X86_64_LINUX@"
    end
  end

  def install
    bin.install "flight-manual"
    doc.install "README.md", "CHANGELOG.md"
    (share/"licenses/flight-manual").install Dir["licenses/*"]
  end

  test do
    assert_equal "flight-manual #{version}", shell_output("#{bin}/flight-manual --version").strip
    (testpath/"site.fm").write <<~EOS
      format 1
      title Test
      url https://example.com/
      pages {
          index.md "" Test
      }
    EOS
    (testpath/"index.md").write "# Test\n\nOne page.\n"
    system bin/"flight-manual", "build", "out"
    assert_path_exists testpath/"out/index.html"
  end
end
}
file mkdir [file join $tap Formula]
set out [open [file join $tap Formula flight-manual.rb] w]
puts -nonewline $out [string map $map $formula]
close $out
puts "wrote [file join $tap Formula flight-manual.rb] for $version"
