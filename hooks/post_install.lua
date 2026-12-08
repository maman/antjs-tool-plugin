local platform = require("platform")

local NEEDS_CARES = {
    ["12.2.8f8451f4.0"] = true,
}

local function quote(path)
    return "'" .. path:gsub("'", "'\\''") .. "'"
end

local function succeeded(status)
    return status == 0 or status == true
end

local function capture(command)
    local pipe = io.popen(command .. " 2>&1")
    if pipe == nil then
        return ""
    end
    local output = pipe:read("*a") or ""
    pipe:close()
    return output
end

function PLUGIN:PostInstall(ctx)
    local sdk = ctx.sdkInfo[PLUGIN.name]
    local binary = sdk.path .. "/" .. platform.binary()

    os.rename(sdk.path .. "/" .. platform.target(), binary)

    if platform.os() == "windows" then
        return
    end

    local version_command = quote(binary) .. " --version"
    os.execute("chmod +x " .. quote(binary))
    if succeeded(os.execute(version_command .. " > /dev/null 2>&1")) then
        return
    end

    local output = capture(version_command)
    local missing_cares = platform.os() == "darwin" and NEEDS_CARES[sdk.version] and output:find("libcares", 1, true)
    if not missing_cares then
        error("ant was installed but `ant --version` failed to run:\n" .. output)
    end

    print("")
    print("  ant " .. sdk.version .. " was installed but could not run: this macOS build")
    print("  links against c-ares. Install it and retry `ant --version`:")
    print("")
    print("      brew install c-ares")
    print("")
end
