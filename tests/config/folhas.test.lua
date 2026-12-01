-- config/hypr/mare/folhas.lua: as folhas por assunto (issue 24). α a ε ficam
-- sempre na ilha; um app de um assunto abre na folha dele; δ não puxa nada; ε
-- puxa o que a pessoa escolher. Os nomes batem com o Folhas.js do Maré.
local T = dofile((arg[0]:match("^(.*)/") or ".") .. "/harness.lua")

local F = dofile(T.repo .. "/config/hypr/mare/folhas.lua")

-- Uma regex do Hyprland (RE2) traduzida para padrão do Lua, só no que as
-- folhas usam: "(?i)^(a|b)$", "\\X" (X literal) e ".+".
local function padrao_lua(alt)
    local out, i = {}, 1
    while i <= #alt do
        local c = alt:sub(i, i)
        if c == "\\" then
            out[#out + 1] = "%" .. alt:sub(i + 1, i + 1)
            i = i + 2
        elseif alt:sub(i, i + 1) == ".+" then
            out[#out + 1] = ".+"
            i = i + 2
        elseif c:match("[%^%$%(%)%%%.%[%]%*%+%-%?]") then
            out[#out + 1] = "%" .. c
            i = i + 1
        else
            out[#out + 1] = c
            i = i + 1
        end
    end
    return "^" .. table.concat(out) .. "$"
end

local function casa(regex, texto)
    local corpo = regex:match("^%(%?i%)%^%((.*)%)%$$")
    T.ok(corpo, "forma esperada: " .. regex)
    for alt in (corpo .. "|"):gmatch("(.-)|") do
        if texto:lower():match(padrao_lua(alt):lower()) then return true end
    end
    return false
end

local function regra(rs, nome)
    for _, r in ipairs(rs) do if r.name == nome then return r end end
end

T.t("cinco folhas, na ordem: desenvolvimento, infraestrutura, mídia, livre, personalizado", function()
    local nomes = {}
    for i, f in ipairs(F.folhas) do
        T.eq(i, f.id)
        nomes[#nomes + 1] = f.nome
    end
    T.eq({ "desenvolvimento", "infraestrutura", "mídia", "livre", "personalizado" }, nomes)
end)

T.t("as cinco ficam na ilha mesmo vazias; desligado, deixam de ficar", function()
    T.eq({ { workspace = "1", persistent = true }, { workspace = "2", persistent = true }, { workspace = "3", persistent = true },
           { workspace = "4", persistent = true }, { workspace = "5", persistent = true } }, F.fixas())
    for _, r in ipairs(F.fixas({ ligado = false })) do T.eq(false, r.persistent) end
end)

T.t("cada app abre na folha do assunto, sem diferença de maiúsculas", function()
    local rs = F.regras()
    local dev, infra, midia = regra(rs, "folha-desenvolvimento"), regra(rs, "folha-infraestrutura"), regra(rs, "folha-midia")
    T.eq("1", dev.workspace)
    T.eq("2", infra.workspace)
    T.eq("3", midia.workspace)
    for _, c in ipairs({ "code", "Code", "dev.zed.Zed", "jetbrains-idea", "jetbrains-pycharm" }) do T.ok(casa(dev.match.class, c), c) end
    for _, c in ipairs({ "org.remmina.Remmina", "DBeaver", "virt-manager" }) do T.ok(casa(infra.match.class, c), c) end
    for _, c in ipairs({ "mpv", "MPV", "vlc", "Spotify", "com.obsproject.Studio" }) do T.ok(casa(midia.match.class, c), c) end
end)

T.t("ponto e hífen são literais: codeXoss não é code-oss, org-remmina não é org.remmina", function()
    local rs = F.regras()
    T.ok(not casa(regra(rs, "folha-desenvolvimento").match.class, "codeXoss"))
    T.ok(not casa(regra(rs, "folha-infraestrutura").match.class, "orgXremminaXRemmina"))
    T.has(regra(rs, "folha-desenvolvimento").match.class, "code\\-oss")
    T.has(regra(rs, "folha-desenvolvimento").match.class, "dev\\.zed\\.Zed")
end)

T.t("os apps do Mk (janelas do Quickshell) vão pelo título", function()
    local rs = F.regras()
    T.eq("^(MkTunes|MkCorte)$", regra(rs, "folha-midia-titulo").match.title)
    T.eq("^(MkPorto)$", regra(rs, "folha-infraestrutura-titulo").match.title)
    T.eq("^(MkEscrita)$", regra(rs, "folha-desenvolvimento-titulo").match.title)
end)

T.t("a δ (livre) não puxa nada; a ε só puxa o que a pessoa escolher", function()
    local rs = F.regras()
    for _, r in ipairs(rs) do T.ok(r.workspace ~= "4", "nada vai para a 4 sozinho: " .. r.name) end
    T.eq(false, regra(rs, "folha-personalizada").enabled)
    local p = regra(F.regras({ proprias = { "org.gnome.Nautilus", "firefox" } }), "folha-personalizada")
    T.eq(true, p.enabled)
    T.eq("5", p.workspace)
    T.ok(casa(p.match.class, "firefox"))
    T.ok(casa(p.match.class, "org.gnome.Nautilus"))
end)

T.t("desligado: toda regra fica desligada, com o mesmo nome (o Hyprland troca a de antes)", function()
    local nomes = {}
    for _, r in ipairs(F.regras()) do nomes[#nomes + 1] = r.name end
    local off = F.regras({ ligado = false })
    for i, r in ipairs(off) do
        T.eq(nomes[i], r.name)
        T.eq(false, r.enabled, r.name)
    end
end)

T.t("junto falso: a janela vai sozinha (silent), você fica onde está", function()
    for _, r in ipairs(F.regras({ junto = false })) do T.ok(r.workspace:match("^%d silent$"), r.name .. ": " .. r.workspace) end
end)

T.t("carregado pelo hyprland.lua: as fixas e as regras no Hyprland, de fábrica", function()
    local s = T.session({ only = "mare.folhas" })
    T.eq(5, #s.log.workspaces)
    T.eq(#F.regras(), #s.log.rules)
end)

T.t("os nomes das folhas batem com o Folhas.js do Maré", function()
    local js = T.slurp(T.repo .. "/shell/mare/Folhas.js")
    for _, f in ipairs(F.folhas) do
        T.has(js, '{ id: ' .. f.id .. ', name: "' .. f.nome .. '"', f.nome)
    end
end)

T.finish()

T.t("uma classe com espaço (GitHub Desktop) vale como está na folha personalizada", function()
    local r = regra(F.regras({ proprias = { "GitHub Desktop" } }), F.folhas[5].regra)
    T.ok(casa(r.match.class, "GitHub Desktop"))
    T.ok(casa(r.match.class, "github desktop"))
    T.ok(not casa(r.match.class, "GitHub"))
end)
