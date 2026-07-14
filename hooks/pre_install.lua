--- Returns download information for a specific ant version.
---
--- Ant release assets are named `ant-<target>.zip`, where <target> matches the
--- antjs manifest naming (e.g. darwin-aarch64, linux-x64, linux-x64-musl,
--- windows-x64). mise extracts the .zip automatically; the archive contains a
--- single `ant` (or `ant.exe`) binary at its root.
---
--- Documentation: https://mise.jdx.dev/tool-plugin-development.html#preinstall-hook
--- @param ctx PreInstallCtx Context (version, runtimeVersion)
--- @return PreInstallResult Version and download information
function PLUGIN:PreInstall(ctx)
    local version = ctx.version
    local target = get_target()

    local url = "https://github.com/theMackabu/ant/releases/download/v" .. version .. "/ant-" .. target .. ".zip"

    return {
        version = version,
        url = url,
        note = "Downloading ant " .. version .. " (" .. target .. ")",
    }
end

--- Maps the mise runtime platform to an ant release target token.
--- Handles both lower- and upper-cased RUNTIME fields defensively.
--- @return string target e.g. "darwin-aarch64", "linux-x64-musl", "windows-x64"
function get_target() -- luacheck: ignore
    local os_name = tostring(RUNTIME.osType):lower()
    local arch = tostring(RUNTIME.archType):lower()

    -- Normalize architecture to ant's naming (x64 / aarch64).
    local arch_map = {
        amd64 = "x64",
        x86_64 = "x64",
        x64 = "x64",
        arm64 = "aarch64",
        aarch64 = "aarch64",
    }
    local arch_token = arch_map[arch]
    if arch_token == nil then
        error("Unsupported architecture for ant: " .. tostring(RUNTIME.archType))
    end

    local supported_os = { darwin = true, linux = true, windows = true }
    if not supported_os[os_name] then
        error("Unsupported OS for ant: " .. tostring(RUNTIME.osType))
    end

    local target = os_name .. "-" .. arch_token

    -- Alpine / musl Linux uses a dedicated build.
    if os_name == "linux" and tostring(RUNTIME.envType):lower() == "musl" then
        target = target .. "-musl"
    end

    return target
end
