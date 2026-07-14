--- Exposes the installed ant binary on PATH.
---
--- The release archive contains the `ant` (or `ant.exe`) binary at its root, and
--- mise extracts it straight into the install path — so the install path *is* the
--- bin directory. Pointing PATH here avoids having to create a bin/ directory and
--- move the binary into it, which would need POSIX-only shell commands and break
--- on Windows. See hooks/post_install.lua.
---
--- Documentation: https://mise.jdx.dev/tool-plugin-development.html#envkeys-hook
--- @param ctx EnvKeysCtx Context (path, runtimeVersion, sdkInfo)
--- @return EnvKey[] List of environment variable definitions
function PLUGIN:EnvKeys(ctx)
    local mainPath = ctx.path
    return {
        {
            key = "PATH",
            value = mainPath,
        },
    }
end
