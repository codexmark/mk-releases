-- Onde o Mk está instalado. A config do Hyprland fica em <raiz>/hypr e o
-- shell Maré em <raiz>/shell (normalmente ~/.config/mk). O Maré não vai
-- para ~/.config/quickshell: aquela pasta pode pertencer a outro desktop, que
-- a recria e apaga o que não reconhece.
local hypr = debug.getinfo(1, "S").source:match("^@(.*/)mare/") or "./"
local root = hypr:match("^(.*/)hypr/$") or (hypr .. "../")

-- Um caminho como argumento de um comando do sh (o hl.exec_cmd passa a linha
-- ao sh): entre aspas simples, e a aspa simples de dentro escrita '\''. Uma
-- pasta pessoal como "/home/o'neil" quebraria o Maré, os atalhos e o
-- hypridle; com o resto ($, ;, espaço) as aspas simples já bastam.
local function sh(path)
    return "'" .. (tostring(path):gsub("'", "'\\''")) .. "'"
end

return {
    sh = sh,
    root = root,
    hypr = hypr,
    shell = root .. "shell",
    ghostty = root .. "ghostty/config",
    log = (os.getenv("XDG_CACHE_HOME") or ((os.getenv("HOME") or "") .. "/.cache")) .. "/mk",
}
