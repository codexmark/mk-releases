-- config/hypr/mare/paths.lua: paths.sh põe um caminho num comando do sh sem
-- que espaço, aspa, $, ; ou # mudem o comando (issue 16). O hl.exec_cmd passa
-- a linha inteira ao sh: binds.lua e autostart.lua montam com paths.sh.
local T = dofile((arg[0]:match("^(.*)/") or ".") .. "/harness.lua")

local paths = dofile(T.repo .. "/config/hypr/mare/paths.lua")

-- O que o sh entrega como argumento de `printf '%s\n' <caminho>`.
local function through_sh(p)
    local cmd = "printf '%s\\n' " .. paths.sh(p)
    local f = io.popen("sh -c " .. paths.sh(cmd))
    local out = f:read("a")
    f:close()
    return out
end

T.t("um caminho comum vai entre aspas simples, como antes", function()
    T.eq("'/home/ana/.config/mk/shell'", paths.sh("/home/ana/.config/mk/shell"))
end)

T.t("a aspa simples de dentro vira '\\''", function()
    T.eq("'/home/o'\\''neil'", paths.sh("/home/o'neil"))
end)

T.t("o sh recebe o caminho inteiro, seja ele qual for", function()
    for _, p in ipairs({ "/home/João Silva/x", "/home/o'neil/x", "/home/a#b", "/home/x;touch PWNED",
                         "/home/$(id)/`id`", "/home/a\\b", "/home/''/x" }) do
        T.eq(p .. "\n", through_sh(p), p)
    end
end)

T.t("binds.lua e autostart.lua não montam caminho entre aspas à mão", function()
    for _, f in ipairs({ "binds.lua", "autostart.lua" }) do
        local text = T.slurp(T.repo .. "/config/hypr/mare/" .. f)
        T.eq(nil, text:find("'\" .. paths.", 1, true), f)
        T.eq(nil, text:find(".. \"'", 1, true), f)
    end
end)

T.finish()
