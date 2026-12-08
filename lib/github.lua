local fetch = require("fetch")

local REPO = "theMackabu/ant"
local API = "https://api.github.com/repos/" .. REPO

local M = {}

local function has_binary(release)
    for _, asset in ipairs(release.assets or {}) do
        if asset.name:match("^ant%-.+%.zip$") and not asset.name:match("^ant%-sandbox%-") then
            return true
        end
    end
    return false
end

function M.versions()
    local releases, err = fetch.json(API .. "/releases?per_page=100")
    if releases == nil then
        return nil, err
    end

    local versions = {}
    local latest_marked = false
    for _, release in ipairs(releases) do
        if not release.draft and has_binary(release) then
            local note
            if release.prerelease then
                note = "pre-release"
            elseif not latest_marked then
                note = "latest"
                latest_marked = true
            end
            table.insert(versions, { version = release.tag_name:gsub("^v", ""), note = note })
        end
    end
    return versions
end

function M.assets(version)
    local release, _, status = fetch.json(API .. "/releases/tags/v" .. version)
    if release == nil then
        return nil, status
    end

    local assets = {}
    for _, asset in ipairs(release.assets or {}) do
        assets[asset.name] = asset
    end
    return assets
end

function M.asset(api_url)
    return api_url and fetch.json(api_url)
end

function M.sha256(asset)
    local digest = asset and asset.digest
    return type(digest) == "string" and digest:match("^sha256:(%x+)$") or nil
end

function M.download_url(version, name)
    return "https://github.com/" .. REPO .. "/releases/download/v" .. version .. "/" .. name
end

return M
