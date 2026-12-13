function PLUGIN:PreInstall(ctx)
    local clean_version = tostring(ctx.version):gsub("^n8n@", ""):gsub("^v", "")
    local url = "https://github.com/n8n-io/n8n/archive/refs/tags/n8n@" .. clean_version .. ".tar.gz"

    return {
        version = clean_version,
        url = url,
        note = string.format("Fetching n8n (%s) source archive...", clean_version),
    }
end