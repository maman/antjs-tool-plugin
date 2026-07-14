--- Returns the list of installable ant versions.
---
--- Versions come from GitHub Releases on theMackabu/ant. Releases are tagged
--- `v<version>` (e.g. `v12.2.8f8451f4.0`) and ship per-target `ant-<target>.zip`
--- assets, which makes them listable and pinnable — unlike the antjs manifest
--- endpoint, which only ever serves "latest".
---
--- Only releases that actually carry an `ant-*.zip` asset are listed: older tags
--- (v0.x) exist without any downloadable binaries and would 404 on install.
---
--- Note: this hook runs inside mise's ~20s budget and mise's Lua http client is
--- slow, so we deliberately issue a SINGLE request rather than paginating.
---
--- Documentation: https://mise.jdx.dev/tool-plugin-development.html#available-hook
--- @param ctx AvailableCtx Context (args = user arguments)
--- @return AvailableVersion[] List of available versions
function PLUGIN:Available(ctx)
    local http = require("http")
    local json = require("json")

    -- mise injects GitHub authentication automatically, avoiding rate limits.
    local resp, err = http.get({
        url = "https://api.github.com/repos/theMackabu/ant/releases?per_page=100",
    })
    if err ~= nil then
        error("Failed to fetch ant releases: " .. tostring(err))
    end
    if resp.status_code ~= 200 then
        error("GitHub API returned status " .. tostring(resp.status_code))
    end

    local releases = json.decode(resp.body)
    if type(releases) ~= "table" then
        error("Unexpected response from the GitHub releases API")
    end

    local result = {}
    for _, rel in ipairs(releases) do
        if not rel.draft and has_ant_asset(rel) then
            local version = tostring(rel.tag_name):gsub("^v", "")
            table.insert(result, {
                version = version,
                note = rel.prerelease and "pre-release" or nil,
            })
        end
    end

    -- GitHub returns releases newest-first; label the newest stable one.
    for _, v in ipairs(result) do
        if v.note == nil then
            v.note = "latest"
            break
        end
    end

    return result
end

--- Reports whether a release carries at least one downloadable ant binary.
--- @param rel table A GitHub release object
--- @return boolean
function has_ant_asset(rel) -- luacheck: ignore
    if type(rel.assets) ~= "table" then
        return false
    end
    for _, asset in ipairs(rel.assets) do
        -- Match ant-<target>.zip but skip the separate ant-sandbox-* artifacts.
        local name = tostring(asset.name)
        if name:match("^ant%-.+%.zip$") and not name:match("^ant%-sandbox%-") then
            return true
        end
    end
    return false
end
