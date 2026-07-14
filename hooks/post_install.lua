--- Finalises the ant installation and verifies the binary runs.
---
--- mise extracts the release .zip into the install path, leaving a single `ant`
--- (or `ant.exe` on Windows) binary at its ROOT. We deliberately do NOT create a
--- bin/ directory and move it there: that would require `mkdir -p`/`mv`, which do
--- not exist on Windows (cmd.exe), and would break every Windows install. Instead
--- env_keys.lua puts the install root itself on PATH, so no filesystem shuffling
--- — and therefore no shell — is needed on the cross-platform path.
---
--- Note: most ant builds are self-contained, but some macOS release builds link
--- against c-ares (libcares.2.dylib), leaked in from the Homebrew-based CI host.
--- When it is missing the binary cannot even print --version, so on macOS we
--- downgrade a failed verification to an actionable warning rather than failing
--- the install outright — the binary is fine once c-ares is present.
---
--- Documentation: https://mise.jdx.dev/tool-plugin-development.html#postinstall-hook
--- @param ctx PostInstallCtx Context (rootPath, runtimeVersion, sdkInfo)
function PLUGIN:PostInstall(ctx)
    local sdkInfo = ctx.sdkInfo[PLUGIN.name]
    local path = sdkInfo.path

    local os_name = tostring(RUNTIME.osType):lower()
    if os_name == "windows" then
        -- ant.exe is already executable and already on PATH via EnvKeys.
        return
    end

    local binary = path .. "/ant"

    -- Lua 5.1's os.execute returns the exit status; 5.2+ returns true/nil.
    local function ok(code)
        return code == 0 or code == true
    end

    -- The archive preserves the executable bit, but re-assert it defensively.
    os.execute('chmod +x "' .. binary .. '"')

    if not ok(os.execute('"' .. binary .. '" --version > /dev/null 2>&1')) then
        if os_name == "darwin" then
            print("")
            print("  ant was installed but could not run. This macOS build links")
            print("  against c-ares. Install it and retry `ant --version`:")
            print("")
            print("      brew install c-ares")
            print("")
        else
            error("ant was installed but `ant --version` failed to run")
        end
    end
end
