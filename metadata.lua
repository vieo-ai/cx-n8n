-- metadata.lua
-- Plugin metadata and configuration
-- Documentation: https://mise.jdx.dev/tool-plugin-development.html#metadata-lua

PLUGIN = { -- luacheck: ignore
    -- Required: Plugin metadata name
    name = "n8n",

    -- Required: Plugin metadata version
    version = "1.0.0",

    -- Optional: Plugin description
    description = "ClauseOS Hermetic n8n Workflow Automation Engine (Source Build)",

    -- Optional: Plugin author
    author = "vieo-ai",

    -- Optional: License name
    license = "MIT",

    -- Optional: Plugin homepage
    homepage = "https://github.com/vieo-ai/cx-n8n",

    -- Optional: Legacy version files this plugin can parse
    -- legacyFilenames = {
    --     ".n8n-version",
    --     ".n8nrc"
    -- },

    -- Optional: configured mise tools to add to install-hook PATH
    depends = { "node", "pnpm", "python" },
}
