local http = require("http")
local json = require("json")

local M = {}

function M.get(url)
    local request = coroutine.create(function()
        return http.get({ url = url })
    end)

    local args = {}
    while true do
        local results = { coroutine.resume(request, unpack(args)) }
        local ok, resp, err = results[1], results[2], results[3]
        if not ok then
            return nil, tostring(resp):match("^[^\n]*")
        end
        if coroutine.status(request) == "dead" then
            if resp == nil or err ~= nil then
                return nil, tostring(err)
            end
            return resp
        end
        table.remove(results, 1)
        args = { coroutine.yield(unpack(results)) }
    end
end

function M.json(url)
    local resp, err = M.get(url)
    if resp == nil then
        return nil, err
    end
    if resp.status_code ~= 200 then
        return nil, "status " .. resp.status_code, resp.status_code
    end

    local ok, body = pcall(json.decode, resp.body)
    if not ok or type(body) ~= "table" then
        return nil, "invalid JSON", resp.status_code
    end
    return body
end

return M
