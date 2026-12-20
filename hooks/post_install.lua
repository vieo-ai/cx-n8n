local function write_file(path, content)
    local f, err = io.open(path, "w")
    if not f then
        error("Failed to write file " .. path .. ": " .. tostring(err))
    end
    f:write(content)
    f:close()
end

function PLUGIN:PostInstall(ctx)
    local sdk = ctx.sdkInfo["n8n"]
    local dest = sdk.path
    local os_type = RUNTIME.osType:lower()
    local bin_dir = dest .. (os_type == "windows" and "\\bin" or "/bin")
    local cli_entry = "packages/cli/bin/n8n"

    if os_type == "windows" then
        local build_cmd = string.format(
            'powershell -NoProfile -Command "'
                .. "$dest = '%s'; "
                .. "$nested = Get-ChildItem -LiteralPath $dest -Directory -Filter 'n8n-*' | Select-Object -First 1; "
                .. 'if ($nested) { Get-ChildItem -LiteralPath $nested.FullName -Force | Move-Item -Destination $dest -Force; Remove-Item -LiteralPath $nested.FullName -Force }; '
                .. 'Set-Location -LiteralPath $dest; '
                .. "$env:NODE_OPTIONS = '--max-old-space-size=6144'; "
                .. 'pnpm install --frozen-lockfile; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }; '
                .. 'pnpm build; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }'
                .. '"',
            dest
        )
        local ok = os.execute(build_cmd)
        if ok ~= true and ok ~= 0 then
            error("Failed to build n8n monorepo from source in " .. dest .. " (exit: " .. tostring(ok) .. ")")
        end

        os.execute(
            string.format('powershell -NoProfile -Command "New-Item -ItemType Directory -Force -Path \'%s\' | Out-Null"', bin_dir)
        )

        local cmd_shim = table.concat({
            "@echo off",
            "setlocal",
            'set "N8N_ROOT=%~dp0.."',
            'if not defined N8N_USER_FOLDER if defined CLAUSE_DATA_DIR set "N8N_USER_FOLDER=%CLAUSE_DATA_DIR%\\n8n"',
            'if not defined N8N_DIAGNOSTICS_ENABLED set "N8N_DIAGNOSTICS_ENABLED=false"',
            'if not defined N8N_VERSION_NOTIFICATIONS_ENABLED set "N8N_VERSION_NOTIFICATIONS_ENABLED=false"',
            'if not defined N8N_HIRING_BANNER_ENABLED set "N8N_HIRING_BANNER_ENABLED=false"',
            'node "%N8N_ROOT%\\packages\\cli\\bin\\n8n" %*',
            "",
        }, "\r\n")
        write_file(bin_dir .. "\\n8n.cmd", cmd_shim)

        local ps1_shim = table.concat({
            "#!/usr/bin/env pwsh",
            "$N8nRoot = Split-Path -Parent $PSScriptRoot",
            'if (-not $env:N8N_USER_FOLDER -and $env:CLAUSE_DATA_DIR) { $env:N8N_USER_FOLDER = Join-Path $env:CLAUSE_DATA_DIR "n8n" }',
            'if (-not $env:N8N_DIAGNOSTICS_ENABLED) { $env:N8N_DIAGNOSTICS_ENABLED = "false" }',
            'if (-not $env:N8N_VERSION_NOTIFICATIONS_ENABLED) { $env:N8N_VERSION_NOTIFICATIONS_ENABLED = "false" }',
            'if (-not $env:N8N_HIRING_BANNER_ENABLED) { $env:N8N_HIRING_BANNER_ENABLED = "false" }',
            '& node (Join-Path $N8nRoot "packages/cli/bin/n8n") @args',
            "exit $LASTEXITCODE",
            "",
        }, "\n")
        write_file(bin_dir .. "\\n8n.ps1", ps1_shim)
        return
    end

    local build_cmd = string.format(
        'set -e; cd "%s"; '
            .. 'SUB=$(find . -maxdepth 1 -type d -name "n8n-*" | head -n 1); '
            .. 'if [ -n "$SUB" ]; then '
            .. '  shopt -s dotglob 2>/dev/null || true; '
            .. '  mv "$SUB"/* . 2>/dev/null || cp -R "$SUB"/. .; '
            .. '  rm -rf "$SUB"; '
            .. 'fi; '
            .. 'export NODE_OPTIONS="--max-old-space-size=6144"; '
            .. 'pnpm install --frozen-lockfile; '
            .. 'pnpm build',
        dest
    )
    local ok = os.execute(build_cmd)
    if ok ~= true and ok ~= 0 then
        error("Failed to build n8n monorepo from source in " .. dest .. " (exit: " .. tostring(ok) .. ")")
    end

    os.execute(string.format('mkdir -p "%s"', bin_dir))

    local posix_shim = table.concat({
        "#!/usr/bin/env bash",
        "set -euo pipefail",
        'SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"',
        'N8N_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"',
        'if [ -z "${N8N_USER_FOLDER:-}" ] && [ -n "${CLAUSE_DATA_DIR:-}" ]; then',
        '  export N8N_USER_FOLDER="${CLAUSE_DATA_DIR}/n8n"',
        "fi",
        'export N8N_DIAGNOSTICS_ENABLED="${N8N_DIAGNOSTICS_ENABLED:-false}"',
        'export N8N_VERSION_NOTIFICATIONS_ENABLED="${N8N_VERSION_NOTIFICATIONS_ENABLED:-false}"',
        'export N8N_HIRING_BANNER_ENABLED="${N8N_HIRING_BANNER_ENABLED:-false}"',
        'exec node "${N8N_ROOT}/' .. cli_entry .. '" "$@"',
        "",
    }, "\n")
    local shim_path = bin_dir .. "/n8n"
    write_file(shim_path, posix_shim)
    os.execute(string.format('chmod +x "%s" "%s/%s"', shim_path, dest, cli_entry))
end