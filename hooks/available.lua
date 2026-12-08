local github = require("github")
local manifest = require("manifest")

function PLUGIN:Available()
    local versions, reason = github.versions()

    if versions == nil then
        local latest = manifest.latest()
        if latest == nil then
            error("Failed to list ant releases from GitHub (" .. reason .. ") or the antjs manifest")
        end
        print(
            "GitHub could not list ant releases ("
                .. reason
                .. "); showing only the newest. Configure a GitHub token for mise (e.g. GITHUB_TOKEN) for the full list."
        )
        versions = { { version = latest, note = "latest" } }
    end

    table.insert(versions, { version = "canary", note = "rolling build of master" })
    return versions
end
