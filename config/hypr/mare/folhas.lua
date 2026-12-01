-- As folhas por assunto (issue 24). As cinco primeiras folhas (α a ε) ficam
-- sempre na ilha, mesmo vazias, e cada uma tem um assunto:
--   α desenvolvimento, β infraestrutura, γ mídia, δ livre, ε personalizado.
-- Um app de um assunto abre na folha dele (e você vai junto); o resto abre
-- onde você está. A δ não puxa nada: é a folha livre. A ε puxa os apps que
-- você escolher em Ajustes › Folhas. Projetos de ~/Work ficam da ζ em diante.
--
-- Este arquivo é a fonte das classes. Os Ajustes não repetem a lista: o
-- ajustes.lua (gerado pelo Maré) só chama aplicar() com as escolhas, e as
-- regras são redeclaradas com os mesmos nomes (o Hyprland troca a de mesmo
-- nome). Os nomes das folhas também estão no Maré (Folhas.js); um teste
-- confere que batem (tests/config/folhas.test.lua).

local M = {}

-- `classes`: nomes exatos de classe (sem diferença de maiúsculas);
-- `padroes`: expressões regulares inteiras (ex.: os IDEs da JetBrains);
-- `titulos`: título exato (os apps do Mk, que são janelas do Quickshell).
M.folhas = {
    { id = 1, nome = "desenvolvimento", regra = "folha-desenvolvimento",
      classes = { "code", "code-oss", "codium", "vscodium", "dev.zed.Zed", "zed", "sublime_text",
          "emacs", "neovide", "Godot", "org.gnome.Builder", "android-studio", "Postman", "insomnia",
          "bruno", "GitHub Desktop", "GitKraken", "jetbrains-toolbox" },
      padroes = { "jetbrains-.+" },
      titulos = { "MkEscrita" } },
    { id = 2, nome = "infraestrutura", regra = "folha-infraestrutura",
      classes = { "virt-manager", ".virt-manager-wrapped", "org.remmina.Remmina", "org.wireshark.Wireshark",
          "wireshark", "DBeaver", "pgadmin4", "Docker Desktop", "io.podman_desktop.PodmanDesktop",
          "org.gnome.Boxes", "VirtualBox Manager", "VirtualBox Machine", "filezilla", "putty", "Termius", "Lens" },
      titulos = { "MkPorto" } },
    { id = 3, nome = "mídia", regra = "folha-midia",
      classes = { "mpv", "vlc", "io.github.celluloid_player.Celluloid", "Spotify", "rhythmbox",
          "org.gnome.Music", "org.gnome.Lollypop", "org.kde.elisa", "audacious",
          "org.strawberrymusicplayer.strawberry", "com.obsproject.Studio", "obs", "org.kde.kdenlive",
          "org.shotcut.Shotcut", "audacity", "org.gnome.Totem", "org.gnome.Showtime" },
      titulos = { "MkTunes", "MkCorte" } },
    { id = 4, nome = "livre" },
    { id = 5, nome = "personalizado", regra = "folha-personalizada" },
}

-- Uma classe vira texto de regex: ponto e outros símbolos valem literalmente.
local function literal(s)
    return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?%{%}%|\\]", function(c) return "\\" .. c end))
end

-- O match de uma folha: "(?i)^(a|b|padrão)$" na classe, ou nil se não há.
function M.padrao(lista, padroes)
    local partes = {}
    for _, c in ipairs(lista or {}) do partes[#partes + 1] = literal(c) end
    for _, p in ipairs(padroes or {}) do partes[#partes + 1] = p end
    if #partes == 0 then return nil end
    return "(?i)^(" .. table.concat(partes, "|") .. ")$"
end

-- As regras, prontas para o hl.window_rule (uma ou duas por folha: classe e
-- título). Sem `hl`, para os testes.
--   ligado (true): as folhas fixas e o roteamento; falso desliga tudo.
--   junto (true): você vai junto para a folha; falso, a janela vai sozinha.
--   proprias: as classes da folha personalizada (ε).
function M.regras(opcoes)
    opcoes = opcoes or {}
    local ligado = opcoes.ligado ~= false
    local destino = function(id) return opcoes.junto == false and (id .. " silent") or tostring(id) end
    local out = {}
    for _, f in ipairs(M.folhas) do
        if f.regra then
            local classes = f.id == 5 and (opcoes.proprias or {}) or f.classes
            local m = M.padrao(classes, f.padroes)
            out[#out + 1] = { name = f.regra, match = { class = m or "^$" }, workspace = destino(f.id),
                enabled = ligado and m ~= nil }
            if f.titulos then
                out[#out + 1] = { name = f.regra .. "-titulo", match = { title = "^(" .. table.concat(f.titulos, "|") .. ")$" },
                    workspace = destino(f.id), enabled = ligado }
            end
        end
    end
    return out
end

-- As folhas que ficam na ilha mesmo vazias.
function M.fixas(opcoes)
    local ligado = not opcoes or opcoes.ligado ~= false
    local out = {}
    for _, f in ipairs(M.folhas) do
        out[#out + 1] = { workspace = tostring(f.id), persistent = ligado }
    end
    return out
end

-- Aplica no Hyprland. Chamado aqui (as escolhas de fábrica) e de novo pelo
-- ajustes.lua e pelo eval dos Ajustes, com as escolhas da pessoa.
function M.aplicar(opcoes)
    for _, r in ipairs(M.fixas(opcoes)) do hl.workspace_rule(r) end
    for _, r in ipairs(M.regras(opcoes)) do hl.window_rule(r) end
end

if hl then M.aplicar() end

return M
