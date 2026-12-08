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
mise use antjs@17.1.b2627520.0          # pin in ./mise.toml
mise use -g antjs@latest                # newest release, globally
mise use antjs@canary                   # rolling CI build of master
ant --version
```

> **The plugin is `antjs`; the binary is `ant`.** You manage versions with
> `mise use antjs@…`, but the executable it puts on your `PATH` — and the command
> you actually run — is `ant`.

Versions are GitHub release tags with the leading `v` stripped — tag
`v17.1.b2627520.0` becomes `antjs@17.1.b2627520.0`.

Only releases that actually ship binaries are listed. About half of upstream's
releases (everything before `0.7.0`, plus `0.10.0`) were tagged without
downloadable assets and would 404 on install, so the plugin filters them out
rather than advertising versions you cannot install.

## How it works

Ant is distributed through two channels, and the plugin uses both:

| Source | Used for |
| --- | --- |
| **`manifest.antjs.org`** — the official installer's API | resolving every install: release versions and the `canary` channel |
| **GitHub Releases** | listing versions; SHA-256 digests; fallback when the manifest is unavailable |

The manifest is the primary source. It resolves any single release
(`/v1/version/<version>`), names the newest one (`/v1/version/get-tag`) and
serves the rolling stable and canary builds (`/v1/latest?channel=…`). Two things
it does not have are a route that *enumerates* versions and checksums, and
GitHub fills exactly those gaps: `ls-remote` is answered by GitHub Releases, and
each release download is verified against the SHA-256 digest GitHub records for
the asset.

Neither API is a single point of failure. If the manifest is down, release
versions resolve straight from GitHub Releases. If GitHub is unreachable or
rate-limited, `ls-remote` shows only the newest release and `canary` (with a
notice), and installs proceed through the manifest without a checksum.

### Canary

`antjs@canary` is the newest CI build of `master`. It is a rolling version: mise
installs it once and keeps it, so refresh it explicitly:

```bash
mise install --force antjs@canary
```

`ant --version` reports the build as `(canary)` with its build date. Canary
builds are served as a bare binary rather than a zip and have no published
checksum; `post_install` renames the download to `ant` (`ant.exe` on Windows).
`latest` never resolves to canary.

Each release ships one `ant-<target>.zip` per platform:

```
darwin-x64   darwin-aarch64
linux-x64    linux-aarch64    linux-x64-musl    linux-aarch64-musl
windows-x64
```

`pre_install` maps `RUNTIME.osType` / `archType` / `envType` onto that target,
asks the manifest for that version, and hands mise the asset URL together with
its SHA-256 digest — so the download is checksum-verified before it is
extracted. A version that does not exist, or has no build for your platform,
fails up front with a clear message.

Windows on ARM has no native build; it gets `windows-x64`, which runs under
Windows' x64 emulation.

mise extracts the zip automatically. The archive holds a
single `ant` (or `ant.exe`) binary at its **root**, so the install directory *is*
the bin directory — `env_keys` just puts it on `PATH`. Nothing is moved or
`mkdir`'d, which is what keeps installs working on Windows, where `mkdir -p` and
`mv` do not exist.

<details>
<summary><strong>macOS: <code>12.2.8f8451f4.0</code> needs c-ares</strong></summary>

Ant builds are self-contained, with one known exception: the macOS binaries of
`12.2.8f8451f4.0` link against `libcares.2.dylib` — a Homebrew dependency that
leaked in from the CI build host. Releases before and after it are unaffected.
If that version fails to start with `Library not loaded: .../libcares.2.dylib`:

```bash
brew install c-ares
```

`post_install` checks for this only on that version: when the loader reports the
missing library it prints the hint above instead of failing the install, since
the binary is fine once c-ares is present. For every other version, a failure to
run `ant --version` fails the install and prints the binary's output.

</details>

## Development

```bash
mise plugin link --force antjs .   # link this checkout
mise run test                      # link, ls-remote, install, execute
mise run lint                      # stylua + lua-language-server + actionlint (hk)
mise run ci                        # lint + test
mise --debug install antjs@17.1.b2627520.0
```

`mise run test` installs both a pinned version and `latest`, and executes each,
so it proves ant *runs* rather than merely that it installed — and notices when a
new upstream release changes shape.

### Notes for plugin authors

Three things that cost real debugging time here, and are not obvious from the
docs:

- **mise's Lua `http` client is slow** — roughly 10–30x slower than curl for the
  same payload. `available.lua` therefore issues exactly **one** request;
  paginating the (fat) releases API
  (~650 KB for one page of 100) blew mise's ~20s hook budget and made
  `ls-remote` time out intermittently.
- **`http.get` cannot be wrapped in `pcall`, and it *raises* on transport
  failure.** It yields to mise's async runtime, and on Lua 5.1 a yield cannot
  cross a `pcall` — every call then looks like an error. Worse, a DNS failure or
  refused connection is raised rather than returned as `err`, so it aborts the
  hook. `lib/fetch.lua` runs the request in a coroutine and forwards its
  yields, which turns those failures back into return values.
- **`systemDependencies` must be a flat `{ brew = "pkg" }` map.** The nested
  vfox form (`packages` / `optional` / `sharedlib`) is rejected by mise, which
  then discards the entire block with only a warning.
- **`post_install` runs on Windows too.** Shelling out to POSIX `mkdir -p`/`mv`
  aborts every Windows install after an otherwise successful download.

## Files

- `metadata.lua` — plugin metadata
- `hooks/available.lua` — lists versions (GitHub Releases, plus `canary`)
- `hooks/pre_install.lua` — resolves the download URL and SHA-256 for a version
- `hooks/post_install.lua` — names the binary, verifies it runs, c-ares hint
- `hooks/env_keys.lua` — puts the install dir on `PATH`
- `lib/manifest.lua` — `manifest.antjs.org` client
- `lib/github.lua` — GitHub Releases client
- `lib/platform.lua` — maps the mise runtime onto an ant target
- `lib/fetch.lua` — HTTP GET whose transport failures can be handled
- `mise-tasks/test` — end-to-end install-and-execute test

## License

MIT — see [LICENSE](LICENSE). Ant itself is a separate project by
[@theMackabu](https://github.com/theMackabu/ant).
