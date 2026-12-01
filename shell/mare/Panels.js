.pragma library

// O registro dos painéis do Maré (issue 25): um lugar só para o id (o modo do
// Mare, o nome no IPC "toggle <id>") e o arquivo de cada painel. O Mare lê a
// lista daqui; o Tide carrega o arquivo pelo nome, sem switch. Um painel novo
// é uma linha aqui (e o arquivo, e a linha na tabela do README do shell).
// Os de extensões (ext:<id>) não estão aqui: vêm do Extensions.qml.
//
//   file: o .qml (sem a extensão) que o Tide carrega quando o painel abre
//   kept: fica carregado o tempo todo (a busca, para abrir na hora)
//   sheet: não desce da ilha; é uma folha à parte (os Ajustes)

var panels = [
    { id: "project", file: "ProjectPanel" },
    { id: "volume", file: "VolumePanel" },
    { id: "power", file: "PowerPanel" },
    { id: "network", file: "NetworkPanel" },
    { id: "calendar", file: "CalendarPanel" },
    { id: "picker", file: "PickerPanel" },
    { id: "launcher", file: "LauncherPanel", kept: true },
    { id: "switcher", file: "SwitcherPanel" },
    { id: "notifications", file: "NotificationsPanel" },
    { id: "session", file: "SessionPanel" },
    { id: "media", file: "MediaPanel" },
    { id: "bluetooth", file: "BluetoothPanel" },
    { id: "display", file: "DisplayPanel" },
    { id: "system", file: "SystemPanel" },
    { id: "clipboard", file: "ClipboardPanel" },
    { id: "wallpaper", file: "WallpaperPanel" },
    { id: "settings", file: "", sheet: true },
    { id: "capture", file: "CapturePanel" },
    { id: "emoji", file: "EmojiPanel" },
    { id: "controls", file: "ControlsPanel" }
];

// Os passageiros: aparecem sozinhos e voltam ao repouso (Mare.flash).
var transients = [
    { id: "toast", file: "ToastView" },
    { id: "osd", file: "OsdView" }
];

function ids(list) {
    return list.map(function (p) { return p.id; });
}

// O arquivo que o Tide carrega no modo `mode`: "" para o repouso, os Ajustes,
// a busca (que tem Loader próprio) e o que não está no registro.
function fileOf(mode) {
    var all = panels.concat(transients);
    for (var i = 0; i < all.length; i++)
        if (all[i].id === mode)
            return all[i].kept || all[i].sheet ? "" : all[i].file;
    return "";
}
