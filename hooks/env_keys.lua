function PLUGIN:EnvKeys(ctx)
    local mainPath = ctx.path
    local os_type = RUNTIME.osType:lower()
    local bin_dir = os_type == "windows" and (mainPath .. "\\bin") or (mainPath .. "/bin")

    local keys = {
        { key = "N8N_HOME", value = mainPath },
        { key = "N8N_DIAGNOSTICS_ENABLED", value = "false" },
        { key = "N8N_VERSION_NOTIFICATIONS_ENABLED", value = "false" },
        { key = "N8N_HIRING_BANNER_ENABLED", value = "false" },
        { key = "PATH", value = bin_dir },
    }

    local clause_data = os.getenv("CLAUSE_DATA_DIR")
    if clause_data and clause_data ~= "" then
        local sep = os_type == "windows" and "\\" or "/"
        table.insert(keys, { key = "N8N_USER_FOLDER", value = clause_data .. sep .. "n8n" })
    end

    return keys
end