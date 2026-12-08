local github = require("github")
local manifest = require("manifest")
local platform = require("platform")

local function canary(target)
    local doc = manifest.channel("canary")
    if doc == nil then
        return { url = manifest.channel_url("canary", target) }
    end

    local entry = manifest.entry(doc, target)
    if entry == nil then
        error("ant canary has no build for " .. target .. " right now")
    end
    return { url = entry.download_url }
end

local function release(version, target)
    local name = "ant-" .. target .. ".zip"
    local missing = "ant " .. version .. " does not exist (no release tagged v" .. version .. ")"
    local unavailable = "ant " .. version .. " has no build for " .. target

    local doc, _, manifest_status = manifest.version(version)
    if doc ~= nil then
        local entry = manifest.entry(doc, target)
        if entry == nil then
            error(unavailable)
        end
        local asset = github.asset(entry.artifact and entry.artifact.api_url)
        return { url = entry.download_url, sha256 = github.sha256(asset) }
    end

    local assets, github_status = github.assets(version)
    if github_status == 404 or (assets == nil and manifest_status == 404) then
        error(missing)
    end
    if assets == nil then
        return { url = github.download_url(version, name) }
    end
    if assets[name] == nil then
        error(unavailable)
    end
    return { url = assets[name].browser_download_url, sha256 = github.sha256(assets[name]) }
end

function PLUGIN:PreInstall(ctx)
    local version = ctx.version
    local target = platform.target()

    local download = version == "canary" and canary(target) or release(version, target)
    download.version = version
    download.note = "Downloading ant " .. version .. " (" .. target .. ")"
    return download
end
