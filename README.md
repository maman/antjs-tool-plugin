# mise-ant

A [mise](https://mise.jdx.dev) tool plugin for [**Ant**](https://antjs.org) — a tiny,
fast JavaScript runtime. Built on the vfox-style Lua hook architecture.

Lets you list, pin, and switch ant versions per project, instead of the single
rolling "latest" you get from the official install script.

## Install

```bash
mise plugin install antjs https://github.com/maman/antjs-tool-plugin
```

## Usage

```bash
mise ls-remote antjs                    # list installable versions
mise use antjs@12.1.094641eb.1          # pin in ./mise.toml
mise use -g antjs@latest                # newest release, globally
ant --version
```

> **The plugin is `antjs`; the binary is `ant`.** You manage versions with
> `mise use antjs@…`, but the executable it puts on your `PATH` — and the command
> you actually run — is `ant`.

Versions are GitHub release tags with the leading `v` stripped — tag
`v12.1.094641eb.1` becomes `antjs@12.1.094641eb.1`.

Only releases that actually ship binaries are listed. Upstream has 37 tags but
just **14** carry downloadable assets; the rest would 404 on install, so the
plugin filters them out rather than advertising versions you cannot install.

## How it works

Ant is distributed through two channels, and the choice between them is the
whole design of this plugin:

| Channel | Pinnable? | Self-contained? |
| --- | --- | --- |
| `manifest.antjs.org` — used by the official installer | ❌ latest only | ✅ always |
| **GitHub Releases** — used by this plugin | ✅ per-tag | ⚠️ see [macOS note](#macos-c-ares) |

The manifest endpoint always serves the newest CI build and **silently ignores a
version parameter**, so it cannot list or pin anything. Since listing and pinning
is precisely what a version manager exists to do, this plugin sources binaries
from GitHub Releases instead.

Each release ships one `ant-<target>.zip` per platform:

```
darwin-x64   darwin-aarch64
linux-x64    linux-aarch64    linux-x64-musl    linux-aarch64-musl
windows-x64
```

`pre_install` maps `RUNTIME.osType` / `archType` / `envType` onto that target and
builds the asset URL; mise extracts the zip automatically. The archive holds a
single `ant` (or `ant.exe`) binary at its **root**, so the install directory *is*
the bin directory — `env_keys` just puts it on `PATH`. Nothing is moved or
`mkdir`'d, which is what keeps installs working on Windows, where `mkdir -p` and
`mv` do not exist.

### macOS: c-ares

Most ant builds are self-contained. Some macOS **release** builds, however, link
against `libcares.2.dylib` — a Homebrew dependency that leaks in from the CI
build host. `12.2.8f8451f4.0` is one such build; `12.1.094641eb.1` and earlier
are unaffected. If ant fails to start with
`Library not loaded: .../libcares.2.dylib`:

```bash
brew install c-ares
```

`post_install` surfaces this hint only when the binary genuinely fails to run,
and never fails the install over it — the binary is fine once c-ares is present.
Linux and Windows builds do not link c-ares.

## Development

```bash
mise plugin link --force antjs .   # link this checkout
mise run test                      # link, ls-remote, install, execute
mise run lint                      # stylua + lua-language-server + actionlint (hk)
mise run ci                        # lint + test
mise --debug install antjs@12.1.094641eb.1
```

`mise run test` pins a version that genuinely executes, so it proves ant *runs*
rather than merely that it installed.

### Notes for plugin authors

Three things that cost real debugging time here, and are not obvious from the
docs:

- **mise's Lua `http` client is slow** — roughly 10–30x slower than curl for the
  same payload. `available.lua` therefore issues exactly **one** request;
  paginating the (fat) releases API blew mise's ~20s hook budget and made
  `ls-remote` time out intermittently.
- **`systemDependencies` must be a flat `{ brew = "pkg" }` map.** The nested
  vfox form (`packages` / `optional` / `sharedlib`) is rejected by mise, which
  then discards the entire block with only a warning.
- **`post_install` runs on Windows too.** Shelling out to POSIX `mkdir -p`/`mv`
  aborts every Windows install after an otherwise successful download.

## Files

- `metadata.lua` — plugin metadata + c-ares system dependency
- `hooks/available.lua` — lists versions from the GitHub Releases API
- `hooks/pre_install.lua` — target mapping + release-zip URL
- `hooks/post_install.lua` — asserts the executable bit, verifies the binary runs
- `hooks/env_keys.lua` — puts the install dir on `PATH`
- `mise-tasks/test` — end-to-end install-and-execute test

## License

MIT — see [LICENSE](LICENSE). Ant itself is a separate project by
[@theMackabu](https://github.com/theMackabu/ant).
