-- metadata.lua
-- Plugin metadata and configuration
-- Documentation: https://mise.jdx.dev/tool-plugin-development.html#metadata-lua

PLUGIN = { -- luacheck: ignore
    -- Plugin identifier (lowercase, no spaces), i.e. `mise use antjs@<version>`.
    -- Note this is deliberately NOT the binary name: the plugin is `antjs`, but
    -- the executable it installs (and that users run) is `ant`.
    name = "antjs",

    -- Plugin version (not the tool version).
    version = "1.0.0",

    -- Brief description of the tool.
    description = "Ant — a tiny, fast JavaScript runtime (antjs.org)",

    -- Plugin author/maintainer.
    author = "Achmad Mahardi",

    -- Repository URL for plugin updates. This is the PLUGIN's own repo, not the
    -- upstream tool (which lives at https://github.com/theMackabu/ant).
    updateUrl = "https://github.com/maman/antjs-tool-plugin",

    -- Minimum mise/vfox runtime version required.
    minRuntimeVersion = "0.2.0",

    -- System dependencies (flat manager -> package map, as mise expects; the
    -- nested vfox `packages`/`optional` form is rejected by mise).
    --
    -- Most ant builds are self-contained. Some macOS release builds, however,
    -- link against c-ares (libcares.2.dylib) leaked in from the Homebrew-based
    -- CI host — 12.2.8f8451f4.0 is one such build. Declaring the brew package
    -- scopes the hint to Homebrew users; post_install only surfaces it when a
    -- binary genuinely fails to start.
    systemDependencies = {
        brew = "c-ares",
    },
}
