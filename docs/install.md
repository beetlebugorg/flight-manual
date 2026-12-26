# Install

This page installs the program `flight-manual` from a release, and checks that it runs. The current version is 1.0.0-alpha.12, an alpha: the keys of the site file, the slots of a template, and the hooks of a plugin can change before 1.0.0.

## Homebrew

On macOS and Linux, install the program from the Homebrew tap of beetlebug:

```sh title="Shell"
brew install beetlebugorg/tap/flight-manual
flight-manual version
```

The last command prints `flight-manual 1.0.0-alpha.12`. `brew upgrade flight-manual` installs a new release.

## Download the program

With no Homebrew, download the archive. Each [release](https://github.com/beetlebugorg/flight-manual/releases) has an archive for each platform and the file `SHA256SUMS`. The program is one file with the Tcl runtime of ztcl in it. It needs no other program.

| Platform | `target` |
|---|---|
| Linux on x86_64 | `x86_64-linux` |
| Linux on arm64 | `aarch64-linux` |
| macOS on Intel | `x86_64-macos` |
| macOS on Apple silicon | `aarch64-macos` |

Set `target` to the name of your platform, and run these commands:

```sh title="Shell"
version=1.0.0-alpha.12
target=x86_64-linux
curl -fsSLO https://github.com/beetlebugorg/flight-manual/releases/download/v$version/flight-manual-$version-$target.tar.gz
curl -fsSLO https://github.com/beetlebugorg/flight-manual/releases/download/v$version/SHA256SUMS
sha256sum -c --ignore-missing SHA256SUMS
tar xzf flight-manual-$version-$target.tar.gz
./flight-manual-$version-$target/flight-manual version
```

The last command prints `flight-manual 1.0.0-alpha.12`. On macOS, use `shasum -a 256 flight-manual-$version-$target.tar.gz` in place of `sha256sum`, and compare its output with the line of the archive in `SHA256SUMS`. If you download the archive with a browser on macOS, remove the quarantine attribute before the first run:

```sh title="Shell"
xattr -d com.apple.quarantine flight-manual-$version-$target/flight-manual
```

Put the file `flight-manual` in a folder of the `PATH`. The archive also has the license of Flight Manual and the licenses of ztcl and its parts, in `licenses/`.

The release has no program for Windows yet.

## The capabilities

The program has the capabilities `file`, `channels`, `interp`, `socket`, `event`, `clock`, and `thread` of ztcl, and no other: no `exec` and no `env`. It reads the files of the site and writes the files of the output folder. `interp` makes a child interpreter for each plugin, and the child has only the capabilities that the site file gives in `allow`. `serve` uses `socket` and `event` for a server on 127.0.0.1 only. `thread` sets the PDFs at the same time.

To work on Flight Manual itself, read [CONTRIBUTING.md](https://github.com/beetlebugorg/flight-manual/blob/main/CONTRIBUTING.md).

Next: [A first site](first-site.md).
