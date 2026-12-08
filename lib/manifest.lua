local fetch = require("fetch")

local BASE = "https://manifest.antjs.org/v1"

local M = {}

function M.latest()
    local body = fetch.json(BASE .. "/version/get-tag")
    return body and body.latest
end

function M.version(version)
    return fetch.json(BASE .. "/version/" .. version)
end

function M.channel(channel)
    return fetch.json(BASE .. "/latest?channel=" .. channel)
end

function M.channel_url(channel, target)
    return BASE .. "/download/ant/" .. target .. "?channel=" .. channel
end

function M.entry(manifest, target)
    for _, entry in ipairs(manifest.ant or {}) do
        if entry.target == target and entry.available == true and entry.download_url then
            return entry
        end
    end
end

return M
