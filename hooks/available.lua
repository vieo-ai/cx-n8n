local http = require("http")
local json = require("json")

function PLUGIN:Available(ctx)
    local versions = {}
    local repo_url = "https://api.github.com/repos/n8n-io/n8n/releases?per_page=30"

    local resp, err = http.get({ url = repo_url })
    if err ~= nil then
        error("Failed to fetch n8n releases: " .. err)
    end
    if resp.status_code ~= 200 then
        error("GitHub API returned status " .. resp.status_code)
    end

    local releases = json.decode(resp.body)
    for _, release in ipairs(releases) do
        if not release.draft and not release.prerelease then
            local ver = release.tag_name:gsub("^n8n@", ""):gsub("^v", "")
            if ver:match("^%d+%.%d+%.%d+$") then
                table.insert(versions, { version = ver })
            end
        end
    end

    return versions
end