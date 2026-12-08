local ARCHES = {
    amd64 = "x64",
    x86_64 = "x64",
    x64 = "x64",
    arm64 = "aarch64",
    aarch64 = "aarch64",
}

local SYSTEMS = { darwin = true, linux = true, windows = true }

local M = {}

function M.os()
    return tostring(RUNTIME.osType):lower()
end

function M.binary()
    return M.os() == "windows" and "ant.exe" or "ant"
end

function M.target()
    local os_name = M.os()
    if not SYSTEMS[os_name] then
        error("Unsupported OS for ant: " .. tostring(RUNTIME.osType))
    end

    local arch = ARCHES[tostring(RUNTIME.archType):lower()]
    if arch == nil then
        error("Unsupported architecture for ant: " .. tostring(RUNTIME.archType))
    end

    if os_name == "windows" then
        return "windows-x64"
    end
    if os_name == "linux" and tostring(RUNTIME.envType):lower() == "musl" then
        return "linux-" .. arch .. "-musl"
    end
    return os_name .. "-" .. arch
end

return M
