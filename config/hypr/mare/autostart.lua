-- O que sobe junto com a sessão. Cada linha é um processo independente.
-- Tudo é chamado pelo caminho da instalação do Mk, para a sessão não
-- depender de ~/.config/hypr nem de ~/.config/quickshell (que podem ser de
-- outro desktop). A saída do Maré vai para ~/.cache/mk/mare.log.
local paths = require("mare.paths")

hl.on("hyprland.start", function()
    -- O Maré, no tamanho escolhido nos Ajustes (scripts/mare-start lê e aplica).
    hl.exec_cmd("bash " .. paths.sh(paths.shell .. "/scripts/mare-start"))
    -- Os tempos da página Energia dos Ajustes, quando você já mexeu neles.
    local idle = paths.root .. "hypridle.conf"
    if not package.searchpath("hypridle", paths.root .. "?.conf") then
        idle = paths.hypr .. "hypridle.conf"
    end
    hl.exec_cmd("hypridle -c " .. paths.sh(idle))
    hl.exec_cmd("wl-clip-persist --clipboard regular")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    -- Ícones, cursor e fontes dos apps (sem desfazer a escolha de outro desktop).
    hl.exec_cmd("bash " .. paths.sh(paths.shell .. "/scripts/mare-look"))
    -- O tema e o resto de env.lua para quem nasce pelo D-Bus ou pelo systemd (o
    -- seletor de arquivos, o Nautilus chamado por outro programa).
    hl.exec_cmd("bash " .. paths.sh(paths.shell .. "/scripts/mare-env"))
    hl.exec_cmd("udiskie --automount --no-tray")
end)
