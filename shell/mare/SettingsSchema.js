.pragma library
.import "Keybinds.js" as Keybinds
.import "Folhas.js" as Folhas
.import "ThemePalettes.js" as ThemePalettes

// Os Ajustes do Mk como dados. Cada página é uma lista de linhas; o painel
// desenha todas do mesmo jeito, e a busca procura em todas. Uma linha:
//   key     onde o valor fica em ~/.config/mk/ajustes.json
//   ctl     "switch" | "slider" | "choice"
//   def     o valor de fábrica (o mesmo que o Mk usa sem ajustes.json)
//   hypr    o campo do Hyprland que a linha muda (vai para ajustes.lua e
//           é aplicado na hora com hyprctl eval); sem hypr, é do Maré
//           ("@..." = entra no Lua por um caminho próprio, veja hyprCode)
//   kw      palavras que alguém digitaria na busca e que o texto não usa
//   quando  { outra chave: valor ou [valores] }: a linha só aparece assim
//   precisa "touchpad" | "bateria" | "brilho": some se a
//           máquina não tem (scripts/mare-caps). Vale também numa opção de
//           um "choice" (veja optionShown)
// A ideia vem do Hub do Ryoku: a página é dado, não layout.
//
// O esquema é a autoridade sobre o que vale. O ajustes.json é um arquivo da
// pessoa e pode ter sido mexido à mão: um valor só segue adiante (para o Lua
// do Hyprland, para o hypridle.conf) se for o que a linha aceita (veja
// valid); se não, vale o de fábrica. Quem lê um ajuste aqui dentro usa
// valueOf (ou clean, para todos de uma vez), nunca values[key].

// As páginas dos Ajustes, num lugar só: a chave, o nome, o número e, para as
// que têm conteúdo próprio além das linhas do esquema, o arquivo QML
// (`file`, sem o .qml). O SettingsWindow monta tudo a partir daqui.
var groups = [
    { name: "APARÊNCIA", items: [
        { key: "ilha", name: "Ilha", num: "01" },
        { key: "fundo", name: "Fundo", num: "02" },
        { key: "movimento", name: "Movimento", num: "03" },
        { key: "notificacoes", name: "Notificações", num: "04" },
        { key: "tema", name: "Tema do Maré", num: "05" } ] },
    { name: "JANELAS", items: [
        { key: "janelas", name: "Janelas", num: "06" } ] },
    { name: "DISPOSITIVOS", items: [
        { key: "tela", name: "Tela", num: "07" },
        { key: "monitores", name: "Monitores", num: "08", file: "SettingsMonitorsPage" },
        { key: "som", name: "Som", num: "09" },
        { key: "entrada", name: "Teclado e mouse", num: "10" },
        { key: "energia", name: "Energia", num: "11" },
        { key: "impressoras", name: "Impressoras", num: "12", file: "SettingsPrintersPage" },
        { key: "controle", name: "Controle", num: "13", file: "SettingsGamepadPage" } ] },
    { name: "REDE", items: [
        { key: "vpn", name: "VPN", num: "14", file: "SettingsVpnPage" },
        { key: "dns", name: "DNS", num: "15", file: "SettingsDnsPage" } ] },
    { name: "SISTEMA", items: [
        { key: "apps", name: "Apps padrão", num: "16", file: "SettingsAppsPage" },
        { key: "atualizacoes", name: "Atualizações", num: "17" },
        { key: "atalhos", name: "Atalhos", num: "18", file: "SettingsKeybindsPage" },
        { key: "sobre", name: "Sobre o Mk", num: "19" } ] }
];

var blurbs = {
    "ilha": "A barra no alto da tela: o que ela mostra e quanto do fundo deixa passar.",
    "fundo": "A folha de desenho atrás das janelas, e como o papel de parede pousa sobre ela.",
    "movimento": "A velocidade de tudo que se move: painéis, ilha, janelas e workspaces.",
    "notificacoes": "Os avisos que descem da ilha. Super + Shift + N liga e desliga o não perturbe.",
    "tema": "Combine as cores do Maré com o acabamento da ilha, dos painéis e dos Ajustes.",
    "tela": "Tamanho das coisas na tela e a luz noturna, que esquenta as cores para descansar a vista.",
    "som": "Por onde o som sai e por onde o microfone entra. O volume fica na ilha.",
    "energia": "O que acontece quando você se afasta, e como o computador dorme. Zero quer dizer nunca.",
    "janelas": "Espaços, bordas e cantos das janelas, e as folhas por assunto. Muda na hora, sem reiniciar.",
    "entrada": "Layout do teclado, repetição de teclas, mouse e touchpad.",
    "atualizacoes": "O Mk, os pacotes do Arch e os do AUR. Cada atualização cria um snapshot antes: se algo quebrar, dá para voltar pelo menu do boot.",
    "monitores": "Cada tela ligada: resolução, taxa, escala, posição e rotação.",
    "impressoras": "As impressoras deste computador e as que a rede oferece.",
    "controle": "O controle Xbox (gamepad) e o fone (headset) plugado nele, pelo driver xone.",
    "vpn": "Conexões privadas (WireGuard e OpenVPN) pelo NetworkManager.",
    "dns": "O servidor de nomes de todas as redes de uma vez: o que a rede entrega ou um público (Cloudflare, Quad9, Google, AdGuard).",
    "apps": "Que app abre cada tipo de coisa: páginas, arquivos, texto, imagens, vídeos, música, PDF, e-mail. E o terminal do Mk.",
    "atalhos": "Os atalhos do Mk. Clique num para trocar a tecla; Super sozinho abre a busca.",
    "sobre": "Esta máquina e onde os ajustes ficam guardados."
};

var rows = [
    // Ilha
    { page: "ilha", group: "FORMA", key: "island.restOpacity", label: "Opacidade em repouso",
      desc: "Controla a transparência da ilha quando os painéis estão fechados", ctl: "slider",
      min: 0.5, max: 1, step: 0.02, def: 0.82, unit: "%", kw: "transparência barra" },
    { page: "ilha", group: "FORMA", key: "island.sound", label: "Responder ao som",
      desc: "A borda de baixo da ilha ondula com o que está tocando", ctl: "switch", def: true,
      kw: "música áudio visualizador espectro cava onda" },
    { page: "ilha", group: "BUSCA", key: "launcher.history", label: "Lembrar o que eu abro",
      desc: "O que você abre com frequência sobe na busca, e os três últimos aparecem primeiro. Fica só nesta máquina; desligar apaga",
      ctl: "switch", def: false, kw: "histórico recentes frequentes busca launcher privacidade" },
    { page: "ilha", group: "CONTEÚDO", key: "island.showSystem", label: "Sistema",
      desc: "Temperatura, rede, processador e memória ao lado dos workspaces", ctl: "switch",
      def: true, kw: "cpu memória temperatura rede estatísticas" },
    { page: "ilha", group: "CONTEÚDO", key: "island.showWeather", label: "Clima",
      desc: "Temperatura lá fora, ao lado do relógio", ctl: "switch", def: true, kw: "tempo previsão" },
    { page: "ilha", group: "FOLHAS DE PROJETO", key: "island.leafChanges", label: "Mudanças por gravar",
      desc: "Um ponto em cima da letra da folha quando o projeto dela tem mudança no git", ctl: "switch",
      def: true, kw: "indicador git dirty commit projeto workspace sinal" },
    { page: "ilha", group: "FOLHAS DE PROJETO", key: "island.leafServices", label: "Serviço no ar",
      desc: "Um traço em cima da letra quando o projeto tem container rodando ou porta escutando", ctl: "switch",
      def: true, kw: "indicador docker container porta servidor projeto workspace sinal" },

    // Os blocos do painel Controles (Super + Esc). A sessão e os alternadores
    // ficam sempre.
    { page: "ilha", group: "CONTROLES (SUPER + ESC)", key: "controls.showStats", label: "Leituras",
      desc: "CPU, memória, rede e disco, com o último minuto em gráfico", ctl: "switch", def: true,
      kw: "controles rápidos super esc cpu memória" },
    { page: "ilha", group: "CONTROLES (SUPER + ESC)", key: "controls.showRadios", label: "Wi-Fi e Bluetooth",
      desc: "Ligar e desligar os dois, com a rede em uso", ctl: "switch", def: true, kw: "controles rápidos rede" },
    { page: "ilha", group: "CONTROLES (SUPER + ESC)", key: "controls.showPower", label: "Perfil de energia",
      desc: "Economia, balanceado ou desempenho", ctl: "switch", def: true, kw: "controles rápidos bateria" },
    { page: "ilha", group: "CONTROLES (SUPER + ESC)", key: "controls.showModes", label: "Modos",
      desc: "Apresentação e jogo: sem avisos e sem descanso de tela enquanto durar", ctl: "switch", def: true,
      kw: "controles rápidos apresentar projetar chamada compartilhar tela jogar game não perturbe cafeína" },
    { page: "ilha", group: "CONTROLES (SUPER + ESC)", key: "controls.showLevels", label: "Volume e brilho",
      desc: "Os dois níveis, para arrastar", ctl: "switch", def: true, kw: "controles rápidos som tela" },

    // Fundo
    { page: "fundo", group: "DESENHO", key: "backdrop.letter", label: "Letra do workspace",
      desc: "O α grande no canto e o convite num workspace vazio", ctl: "switch", def: true,
      kw: "grego alfa convite" },
    { page: "fundo", group: "PAPEL DE PAREDE", key: "backdrop.dim", label: "Escurecer a imagem",
      desc: "Quanto o papel de parede escurece para o texto continuar legível", ctl: "slider",
      min: 0, max: 0.8, step: 0.05, def: 0.35, unit: "%", kw: "wallpaper escuro brilho" },
    { page: "fundo", group: "TEXTURA", key: "backdrop.grain", label: "Grão",
      desc: "O ruído fino que faz o preto nunca ser preto", ctl: "slider",
      min: 0, max: 0.16, step: 0.01, def: 0.06, unit: "%", kw: "ruído textura filme" },

    { page: "fundo", group: "PAPEL DE PAREDE", key: "backdrop.transition", label: "Troca de imagem",
      desc: "Maré: a imagem nova sobe atrás de uma onda; tinta: se espalha a partir da ilha; folha: se desdobra de lado; suave: esmaece. Com movimento reduzido, sempre esmaece",
      ctl: "choice", def: "mare", options: [ { v: "mare", label: "maré" }, { v: "tinta", label: "tinta" },
        { v: "folha", label: "folha" }, { v: "suave", label: "suave" } ],
      kw: "transição wallpaper animação trocar onda tinta folha dobra" },
    { page: "fundo", group: "CORES", key: "theme.adapt", label: "Cor do papel de parede",
      desc: "As superfícies pegam um pouco do tom da imagem; o cobre e o texto não mudam",
      ctl: "choice", def: "sutil", options: [ { v: "sutil", label: "sutil" }, { v: "original", label: "original" } ],
      kw: "tema paleta tingir matiz cor adaptativa wallpaper" },

    // Som
    { page: "som", group: "MÍDIA", key: "media.remoteArt", label: "Capas da internet",
      desc: "Alguns players (Spotify, navegador) mandam o endereço da capa em vez de um arquivo; ligado, o Maré baixa a capa de lá",
      ctl: "switch", def: false, kw: "capa álbum rede privacidade mpris player" },

    // Movimento
    { page: "movimento", group: "TUDO", key: "motion.speed", label: "Velocidade",
      desc: "Painéis, ilha, janelas e workspaces", ctl: "choice", def: 1,
      options: [ { v: 0.7, label: "rápido" }, { v: 1, label: "normal" }, { v: 1.4, label: "calmo" }, { v: 0, label: "sem" } ],
      hypr: "@animations", kw: "animação rapidez animar janelas hyprland" },
    { page: "movimento", group: "TUDO", key: "motion.reduce", label: "Reduzir movimento",
      desc: "Sem enfeites que se mexem sozinhos (a onda do som, pulsos, o cursor piscando) e sem passar do ponto; as transições continuam",
      ctl: "switch", def: false, kw: "acessibilidade enjoo tontura vestibular animação parado" },

    // Notificações
    { page: "notificacoes", group: "AVISOS", key: "notify.duration", label: "Tempo na tela",
      desc: "Quanto um aviso fica antes de ir para a lista (os urgentes ficam o dobro)", ctl: "slider",
      min: 2, max: 15, step: 1, def: 5, unit: "s", kw: "notificação toast duração" },

    { page: "tema", group: "CORES", key: "theme.palette", label: "Paleta",
      desc: "Muda as superfícies, o texto e os destaques imediatamente", ctl: "choice", def: "folha",
      options: ThemePalettes.palettes.map(p => ({ v: p.v, label: p.label })),
      kw: "cor tema folha ametista índigo vinho argila mata aurora" },
    { page: "tema", group: "ACABAMENTO", key: "theme.material", label: "Material",
      desc: "O vidro deixa o fundo desfocado aparecer por trás dos painéis", ctl: "choice", def: "solid",
      options: [ { v: "solid", label: "Sólido" }, { v: "smoked", label: "Vidro esfumaçado" },
          { v: "translucent", label: "Vidro translúcido" } ],
      hypr: "@theme.blur", kw: "vidro fosco esfumaçado translúcido transparente blur transparência opacidade" },

    // Tela
    { page: "tela", group: "TAMANHO", key: "ui.scale", label: "Tamanho da interface",
      desc: "Ilha, painéis e ajustes. Ao mudar, o Maré reinicia", ctl: "choice", def: 0.85,
      options: [ { v: 0.75, label: "75%" }, { v: 0.85, label: "85%" }, { v: 1, label: "100%" }, { v: 1.15, label: "115%" } ],
      kw: "tamanho fonte letra grande pequeno zoom interface barra" },
    { page: "tela", group: "TAMANHO", key: "hypr.scale", label: "Escala da tela",
      desc: "Para telas sem ajuste próprio em Monitores, onde a escala é por tela", ctl: "choice", def: 1,
      options: [ { v: 1, label: "100%" }, { v: 1.25, label: "125%" }, { v: 1.5, label: "150%" }, { v: 2, label: "200%" } ],
      hypr: "@monitor.scale", kw: "zoom tamanho hidpi dpi resolução monitor" },
    { page: "tela", group: "LUZ NOTURNA", key: "night.temperature", label: "Calor",
      desc: "Quanto menor, mais quente (6500 K é a cor normal)", ctl: "slider",
      min: 2500, max: 6000, step: 100, def: 4000, unit: "K", kw: "temperatura cor azul hyprsunset" },
    { page: "tela", group: "LUZ NOTURNA", key: "night.auto", label: "Ligar sozinha à noite",
      desc: "Entre as horas abaixo", ctl: "switch", def: false, kw: "automático horário" },
    { page: "tela", group: "LUZ NOTURNA", key: "night.from", label: "Começa às",
      desc: "", ctl: "slider", min: 16, max: 23, step: 1, def: 19, unit: "h",
      quando: { "night.auto": true } },
    { page: "tela", group: "LUZ NOTURNA", key: "night.to", label: "Termina às",
      desc: "", ctl: "slider", min: 4, max: 10, step: 1, def: 6, unit: "h",
      quando: { "night.auto": true } },

    // Energia
    { page: "energia", group: "AO SE AFASTAR", key: "idle.dim", label: "Escurecer a tela",
      desc: "Minutos sem mexer no teclado ou no mouse", ctl: "slider",
      min: 0, max: 30, step: 1, def: 4, unit: "min", precisa: "brilho",
      kw: "inatividade ocioso brilho hypridle" },
    // O descanso de tela do Maré (ScreenSaver.qml): a marca sendo construída,
    // por cima de tudo, até alguém mexer. Faz o papel que era do suspender.
    { page: "energia", group: "AO SE AFASTAR", key: "idle.saver", label: "Descanso de tela",
      desc: "A marca do Mk toma a tela; qualquer tecla ou o mouse devolve", ctl: "slider",
      min: 0, max: 60, step: 1, def: 3, unit: "min", kw: "protetor de tela screensaver inatividade ocioso" },
    { page: "energia", group: "AO SE AFASTAR", key: "idle.lock", label: "Bloquear",
      desc: "Pede a senha para voltar", ctl: "slider",
      min: 0, max: 60, step: 1, def: 5, unit: "min", kw: "bloqueio senha hyprlock tela de bloqueio" },
    { page: "energia", group: "AO SE AFASTAR", key: "idle.off", label: "Desligar a tela",
      desc: "A tela apaga; qualquer tecla acende", ctl: "slider",
      min: 0, max: 120, step: 1, def: 30, unit: "min", kw: "dpms monitor apagar" },
    { page: "energia", group: "BATERIA", key: "power.lowWarn", label: "Avisar bateria fraca",
      desc: "Um aviso quando a carga está acabando", ctl: "switch", def: true, precisa: "bateria",
      kw: "carga pouca acabando notificação" },
    // Uma escolha só, usada em todo lugar: o passo de dormir abaixo, o painel
    // de sessão e a tela de bloqueio (veja sleepMode). O Mk não hiberna.
    { page: "energia", group: "DORMIR", key: "power.sleep", label: "Ao dormir",
      desc: "De fábrica o Mk não dorme: fica o descanso de tela. Suspender guarda na memória e volta na hora",
      ctl: "choice", def: "nada",
      options: [ { v: "suspender", label: "suspender" }, { v: "nada", label: "não dormir" } ],
      kw: "suspender suspensão sleep suspend s3" },
    { page: "energia", group: "DORMIR", key: "idle.suspend", label: "Dormir",
      desc: "Minutos sem uso até o computador dormir sozinho", ctl: "slider",
      min: 0, max: 120, step: 5, def: 30, unit: "min", quando: { "power.sleep": ["suspender"] },
      kw: "suspender suspensão inatividade ocioso sleep" },

    // Janelas
    { page: "janelas", group: "FOLHAS", key: "workspaces.profiles", label: "Folhas por assunto",
      desc: "α desenvolvimento, β infraestrutura, γ mídia, δ livre e ε personalizado ficam sempre na ilha, e cada app abre na folha do assunto dele",
      ctl: "switch", def: true, kw: "workspace área de trabalho ambiente perfil desenvolvimento infraestrutura mídia livre personalizado" },
    { page: "janelas", group: "FOLHAS", key: "workspaces.follow", label: "Ir junto com o app",
      desc: "Abrir um app de outra folha leva você até lá; desligado, ele abre lá e você fica onde está",
      ctl: "switch", def: true, quando: { "workspaces.profiles": true }, kw: "workspace seguir foco silencioso" },
    { page: "janelas", group: "ESPAÇOS", key: "hypr.gapsIn", label: "Entre janelas",
      desc: "O espaço que separa uma janela da outra", ctl: "slider",
      min: 0, max: 24, step: 1, def: 6, unit: "px", hypr: "general.gaps_in", kw: "gaps espaçamento" },
    { page: "janelas", group: "ESPAÇOS", key: "hypr.gapsOut", label: "Até a borda da tela",
      desc: "O espaço entre as janelas e a borda", ctl: "slider",
      min: 0, max: 48, step: 1, def: 12, unit: "px", hypr: "general.gaps_out", kw: "gaps margem" },
    { page: "janelas", group: "FORMA", key: "hypr.border", label: "Borda",
      desc: "A linha fina em osso em volta de cada janela", ctl: "slider",
      min: 0, max: 4, step: 1, def: 1, unit: "px", hypr: "general.border_size", kw: "contorno linha" },
    { page: "janelas", group: "FORMA", key: "hypr.rounding", label: "Cantos",
      desc: "Zero é a folha: cantos retos", ctl: "slider",
      min: 0, max: 16, step: 1, def: 0, unit: "px", hypr: "decoration.rounding", kw: "arredondado raio" },
    { page: "janelas", group: "FORMA", key: "hypr.inactiveOpacity", label: "Janelas em segundo plano",
      desc: "Opacidade das janelas sem foco", ctl: "slider",
      min: 0.6, max: 1, step: 0.02, def: 1, unit: "%", hypr: "decoration.inactive_opacity",
      kw: "transparência inativas foco" },

    // Atualizações
    { page: "atualizacoes", group: "AVISOS", key: "updates.auto", label: "Procurar sozinho",
      desc: "A cada 3 horas, sem sudo e sem baixar nada", ctl: "switch", def: true,
      kw: "update upgrade pacman verificar automático" },
    { page: "atualizacoes", group: "AVISOS", key: "updates.island", label: "Avisar na ilha",
      desc: "Um ícone com o número de atualizações, só quando há alguma", ctl: "switch", def: true,
      kw: "update notificação barra" },

    // Teclado e mouse
    { page: "entrada", group: "TECLADO", key: "hypr.kbLayout", label: "Layout",
      desc: "Com dois layouts, Alt+Shift troca entre eles", ctl: "choice", def: "br",
      options: [ { v: "br", label: "ABNT2" }, { v: "us", label: "US" }, { v: "br,us", label: "ABNT2 + US" } ],
      hypr: "input.kb_layout", kw: "idioma teclado abnt" },
    { page: "entrada", group: "TECLADO", key: "input.caps", label: "Caps Lock",
      desc: "O que a tecla faz", ctl: "choice", def: "normal",
      options: [ { v: "normal", label: "normal" }, { v: "esc", label: "Esc" }, { v: "ctrl", label: "Ctrl" } ],
      hypr: "@kb_options", kw: "maiúsculas escape control vim" },
    { page: "entrada", group: "TECLADO", key: "hypr.repeatRate", label: "Repetição",
      desc: "Letras por segundo com a tecla segurada", ctl: "slider",
      min: 10, max: 60, step: 1, def: 25, unit: "/s", hypr: "input.repeat_rate", kw: "repetir velocidade" },
    { page: "entrada", group: "TECLADO", key: "hypr.repeatDelay", label: "Espera para repetir",
      desc: "Quanto segurar antes de começar a repetir", ctl: "slider",
      min: 150, max: 1000, step: 25, def: 600, unit: "ms", hypr: "input.repeat_delay", kw: "atraso delay" },
    { page: "entrada", group: "MOUSE", key: "hypr.sensitivity", label: "Sensibilidade",
      desc: "Velocidade do ponteiro", ctl: "slider",
      min: -1, max: 1, step: 0.1, def: 0, unit: "", hypr: "input.sensitivity", kw: "ponteiro cursor velocidade" },
    { page: "entrada", group: "TOUCHPAD", key: "hypr.naturalScroll", label: "Rolagem natural",
      desc: "O conteúdo segue os dedos, como no celular", ctl: "switch", def: true,
      hypr: "input.touchpad.natural_scroll", precisa: "touchpad", kw: "scroll inverter" },
    { page: "entrada", group: "TOUCHPAD", key: "hypr.tapToClick", label: "Tocar para clicar",
      desc: "Um toque leve conta como clique", ctl: "switch", def: true,
      hypr: "input.touchpad.tap_to_click", precisa: "touchpad", kw: "toque clique" }
];

// Chaves com página própria (sem linha desenhada pelo painel): só o valor de fábrica.
var hidden = {
    "apps.terminal": "ghostty",
    // As classes de janela que vão para a folha ε (Ajustes › Janelas).
    "workspaces.custom": [],
    // As extensões ligadas (ids), em Ajustes › Sobre o Mk (Extensions.qml).
    "extensions.enabled": [],
    "emoji.recent": [],
    "emoji.tone": 0
};

function defaults() {
    var out = {};
    for (var i = 0; i < rows.length; i++)
        out[rows[i].key] = rows[i].def;
    // A lista de fábrica sai copiada: quem recebe pode mexer na sua.
    for (var k in hidden)
        out[k] = Array.isArray(hidden[k]) ? hidden[k].slice() : hidden[k];
    return out;
}

// A linha aparece? `values` são os ajustes de agora e `caps` o que o
// scripts/mare-caps achou. Sem values não se olha `quando`; sem caps (ainda
// não respondeu), a máquina tem tudo.
function shown(row, values, caps) {
    if (row.precisa && caps && caps[row.precisa] === false)
        return false;
    if (row.quando && values)
        for (var k in row.quando) {
            var want = row.quando[k];
            var v = valueOf(values, k);
            if (Array.isArray(want) ? want.indexOf(v) < 0 : v !== want)
                return false;
        }
    return true;
}

// Uma opção de um "choice" vale nesta máquina? Com `precisa`, ela some como
// a linha some; a que está escolhida fica, para a pessoa ver o que vale (e
// trocar).
function optionShown(row, option, values, caps) {
    return !option.precisa || !caps || caps[option.precisa] !== false
        || (values !== undefined && values !== null && valueOf(values, row.key) === option.v);
}

function options(row, values, caps) {
    return (row.options || []).filter(function (o) { return optionShown(row, o, values, caps); });
}

// Sem values e caps: todas as linhas da página, as escondidas também.
// O arquivo QML próprio de uma página ("" se ela só tem as linhas).
function pageFile(key) {
    for (var g = 0; g < groups.length; g++)
        for (var i = 0; i < groups[g].items.length; i++)
            if (groups[g].items[i].key === key)
                return groups[g].items[i].file || "";
    return "";
}

function pageRows(page, values, caps) {
    return rows.filter(function (r) { return r.page === page && shown(r, values, caps); });
}

function rowOf(key) {
    for (var i = 0; i < rows.length; i++)
        if (rows[i].key === key)
            return rows[i];
    return null;
}

// Mudar esta chave muda o Lua do Hyprland?
// As folhas (workspaces.*) também vão ao Hyprland: pelo folhas.lua, não por
// um campo `hypr` (veja folhasCode).
function touchesHypr(key) {
    if (String(key).indexOf("workspaces.") === 0)
        return true;
    var r = rowOf(key);
    return r !== null && r.hypr !== undefined;
}

// O estado de uma mudança de ajuste, para o IPC `status`: "aguardando"
// enquanto o Hyprland não respondeu ou o arquivo não foi gravado, "erro: ..."
// com o que deu errado por último, "ok" quando tudo assentou.
function statusText(hyprBusy, saving, error) {
    if (hyprBusy)
        return "aguardando: o hyprland";
    if (saving)
        return "aguardando: a gravação";
    return error ? "erro: " + String(error) : "ok";
}

function pageName(key) {
    for (var g = 0; g < groups.length; g++)
        for (var i = 0; i < groups[g].items.length; i++)
            if (groups[g].items[i].key === key) {
                var it = groups[g].items[i];
                return { key: it.key, name: it.name, num: it.num };
            }
    return null;
}

function groupOf(key) {
    for (var g = 0; g < groups.length; g++)
        for (var i = 0; i < groups[g].items.length; i++)
            if (groups[g].items[i].key === key)
                return groups[g].name;
    return "";
}

// Busca sem acento e sem caixa; cada palavra precisa aparecer em algum lugar.
function fold(s) {
    return String(s).toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
}

// Tudo o que dá para achar nos Ajustes: as páginas, os ajustes que aparecem
// agora e os atalhos (Keybinds.js, com o combo que vale agora). Cada um com
// `text`, onde a busca procura. A busca dos Ajustes e a da ilha (o provedor
// de ajustes do LauncherPanel) usam esta mesma lista.
function entries(binds, values, caps) {
    var out = [];
    for (var g = 0; g < groups.length; g++)
        for (var i = 0; i < groups[g].items.length; i++) {
            var p = groups[g].items[i];
            out.push({ page: p.key, key: "", label: p.name, where: "página",
                text: p.name + " " + groups[g].name + " " + (blurbs[p.key] || "") });
        }
    for (var r = 0; r < rows.length; r++) {
        var row = rows[r];
        if (!shown(row, values, caps))
            continue;
        var page = pageName(row.page);
        out.push({ page: row.page, key: row.key, label: row.label, where: page.name + " › " + row.group.toLowerCase(),
            text: row.label + " " + row.desc + " " + row.group + " " + page.name + " " + (row.kw || "") });
    }
    var keybinds = Keybinds.entries(binds);
    for (var s = 0; s < keybinds.length; s++)
        out.push({ page: "atalhos", key: "atalho:" + keybinds[s].id, label: keybinds[s].label, where: "Atalhos › " + keybinds[s].combo,
            text: keybinds[s].label + " " + keybinds[s].combo + " " + keybinds[s].group + " atalho tecla" });
    return out;
}

function search(query, binds, values, caps) {
    var words = fold(query).split(/\s+/).filter(function (w) { return w.length > 0; });
    if (words.length === 0)
        return [];
    var out = [];
    var all = entries(binds, values, caps);
    for (var i = 0; i < all.length && out.length < 9; i++) {
        var t = fold(all[i].text);
        if (words.every(function (w) { return t.indexOf(w) >= 0; }))
            out.push({ page: all[i].page, key: all[i].key, label: all[i].label, where: all[i].where });
    }
    return out;
}

// Mudanças do painel ainda não gravadas, para sobreviver a uma edição do
// ajustes.json por fora no meio (issue 16). `pending` é chave -> { v: valor }
// ou { del: true }. diffInto anota o que mudou de `before` para `after`;
// applyPending põe o que está pendente por cima do que veio do disco: as
// edições de fora ficam, e numa chave mexida pelos dois vale a do painel (a
// mais nova). Não muda nada do que recebe.
function diffInto(pending, before, after) {
    var out = {}, k;
    for (k in pending)
        out[k] = pending[k];
    var keys = {};
    for (k in before)
        keys[k] = true;
    for (k in after)
        keys[k] = true;
    for (k in keys) {
        var a = before ? before[k] : undefined, b = after ? after[k] : undefined;
        if (JSON.stringify(a) === JSON.stringify(b))
            continue;
        out[k] = b === undefined ? { del: true } : { v: b };
    }
    return out;
}

// Dois pendentes num só: o mais novo (`later`) por cima do mais velho.
function applyPendingOver(older, later) {
    var out = {}, k;
    for (k in older)
        out[k] = older[k];
    for (k in later)
        out[k] = later[k];
    return out;
}

function applyPending(disk, pending) {
    var out = {}, k;
    for (k in disk)
        out[k] = disk[k];
    for (k in pending) {
        if (pending[k] && pending[k].del)
            delete out[k];
        else if (pending[k])
            out[k] = pending[k].v;
    }
    return out;
}

// As opções do xkb, montadas dos Ajustes: Alt+Shift só existe com dois
// layouts, e o Caps Lock vira o que a pessoa escolheu.
var capsOptions = { "esc": "caps:escape", "ctrl": "ctrl:nocaps" };

function kbOptions(values) {
    var parts = [];
    if (String(valueOf(values, "hypr.kbLayout")).indexOf(",") >= 0)
        parts.push("grp:alt_shift_toggle");
    // Só o que está na tabela: um valor torto no ajustes.json ("constructor")
    // não vira opção do xkb.
    var caps = valueOf(values, "input.caps");
    if (Object.prototype.hasOwnProperty.call(capsOptions, caps))
        parts.push(capsOptions[caps]);
    return parts.join(",");
}

// As animações do config/hypr/mare/motion.lua (mesmas folhas, curvas e
// velocidades de fábrica; mudou lá, mude aqui). O speed do Hyprland é em
// 100 ms, então motion.speed multiplica: calmo = número maior.
var animations = [
    ["global", 2.4, "mare", ""],
    ["windows", 2.4, "mare", ""],
    ["windowsIn", 2.0, "mare", "popin 95%"],
    ["windowsOut", 1.6, "mareOut", "popin 94%"],
    ["border", 2.0, "mare", ""],
    ["fade", 1.7, "mare", ""],
    ["layers", 2.0, "mare", "fade"],
    ["workspaces", 2.8, "mare", "slide"],
    ["specialWorkspace", 2.4, "mare", "slidevert"]
];

// Uma destas chaves saiu da fábrica, ou foi mexida nesta sessão (`changed`,
// um mapa de chaves)? Só então o Lua fala do assunto: com tudo de fábrica,
// o kb_options e as animações dos arquivos da pessoa ficam em paz.
function ours(values, changed, keys) {
    for (var i = 0; i < keys.length; i++)
        if ((changed && changed[keys[i]]) || valueOf(values, keys[i]) !== rowOf(keys[i]).def)
            return true;
    return false;
}

// "sem" (0) não emite nada: animations.enabled = false já desliga tudo.
function animationCode(values, changed) {
    var speed = Number(valueOf(values, "motion.speed"));
    if (!(speed > 0) || !ours(values, changed, ["motion.speed"]))
        return "";
    var out = "";
    for (var i = 0; i < animations.length; i++) {
        var a = animations[i];
        out += "hl.animation({ leaf = " + luaValue(a[0]) + ", enabled = true, speed = "
            + luaValue(Math.round(a[1] * speed * 100) / 100) + ", bezier = " + luaValue(a[2])
            + (a[3] ? ", style = " + luaValue(a[3]) : "") + " })\n";
    }
    return out;
}

// O ajustes.lua que o Hyprland carrega no login: só as linhas com hypr.
function luaValue(v) {
    if (typeof v === "boolean")
        return v ? "true" : "false";
    // NaN e infinito não têm como escrever em Lua ("NaN" seria uma variável).
    if (typeof v === "number")
        return isFinite(v) ? String(Math.round(v * 1000) / 1000) : "nil";
    // Só texto vira texto: null, lista e objeto não são valor de ajuste.
    if (typeof v !== "string")
        return "nil";
    // Uma quebra de linha crua dentro das aspas é erro de sintaxe no Lua.
    var text = String(v).replace(/\\/g, "\\\\").replace(/"/g, "\\\"");
    return "\"" + text.replace(/\n/g, "\\n").replace(/\r/g, "\\r") + "\"";
}

function hyprTable(values, changed, suspendThemeBlur) {
    var tree = {};
    for (var i = 0; i < rows.length; i++) {
        var row = rows[i];
        if (!row.hypr || row.hypr[0] === "@")
            continue;
        var v = valueOf(values, row.key);
        var parts = row.hypr.split(".");
        var node = tree;
        for (var p = 0; p < parts.length - 1; p++) {
            node[parts[p]] = node[parts[p]] || {};
            node = node[parts[p]];
        }
        node[parts[parts.length - 1]] = v;
    }
    if (ours(values, changed, ["hypr.kbLayout", "input.caps"]))
        tree.input.kb_options = kbOptions(values);
    if (ours(values, changed, ["motion.speed"]))
        tree.animations = { enabled: valueOf(values, "motion.speed") > 0 };
    if (ours(values, changed, ["theme.material"]))
        tree.decoration.blur = { enabled: !suspendThemeBlur && valueOf(values, "theme.material") !== "solid" };
    var emit = function (obj) {
        var items = [];
        for (var k in obj)
            items.push(k + " = " + (typeof obj[k] === "object" ? emit(obj[k]) : luaValue(obj[k])));
        return "{ " + items.join(", ") + " }";
    };
    return emit(tree);
}

// O que está guardado em `values` para a chave, como está (sem conferir);
// undefined se não há. Ajustes que não são um objeto valem como vazios.
function saved(values, key) {
    if (values === null || typeof values !== "object" || Array.isArray(values)
            || !Object.prototype.hasOwnProperty.call(values, key))
        return undefined;
    return values[key];
}

// O valor serve para a linha? Slider: número finito entre min e max. Switch:
// true ou false. Choice: uma das opções, do mesmo tipo ("1.4" não é 1.4).
function valid(row, v) {
    if (!row)
        return false;
    if (row.ctl === "slider")
        return typeof v === "number" && isFinite(v) && v >= row.min && v <= row.max;
    if (row.ctl === "switch")
        return typeof v === "boolean";
    if (row.ctl === "choice") {
        for (var i = 0; i < (row.options || []).length; i++)
            if (row.options[i].v === v)
                return true;
    }
    return false;
}

// Por que `v` não serve para `key` ("" = serve): o mesmo contrato de valid e
// clean, dito em palavras, para quem muda um ajuste (o painel, o IPC) recusar
// antes de gravar e dizer o motivo (issue 16). Chave escondida: do tipo do
// valor de fábrica. "keybinds" é do Keybinds.js, que limpa cada troca: aqui
// só se exige um objeto (ou undefined, que apaga a chave).
function check(key, v) {
    var row = rowOf(key);
    if (row === null) {
        if (key === "keybinds")
            return v === undefined || (v !== null && typeof v === "object" && !Array.isArray(v)) ? "" : "esperava um objeto";
        if (!Object.prototype.hasOwnProperty.call(hidden, key))
            return "ajuste desconhecido: " + key;
        return hiddenWhy(key, v);
    }
    if (valid(row, v))
        return "";
    if (row.ctl === "switch")
        return "esperava true ou false";
    if (row.ctl === "slider")
        return (typeof v === "number" && isFinite(v) ? "fora da faixa" : "esperava um número")
            + ": de " + row.min + " a " + row.max;
    var vale = [];
    for (var i = 0; i < (row.options || []).length; i++)
        vale.push(JSON.stringify(row.options[i].v));
    return "opção que não existe; vale " + vale.join(", ");
}

// O valor que vale para a chave: o guardado, se a linha o aceita (valid); se
// não (não há, é de outro tipo, está fora da faixa ou das opções), o de
// fábrica. Chave que não é de nenhuma linha dá undefined.
function valueOf(values, key) {
    var row = rowOf(key);
    if (row === null)
        return undefined;
    var v = saved(values, key);
    return valid(row, v) ? v : row.def;
}

// Todos os ajustes de uma vez, já limpos: cada linha com o valueOf dela, cada
// chave escondida com o valor guardado se for do tipo do de fábrica (texto,
// número finito, lista). O que não é do esquema (as trocas de "keybinds", que
// o Keybinds.js limpa) passa como está. Não muda os `values` recebidos.
// Uma chave escondida aceita o valor? "" se sim, ou por que não. O mesmo
// contrato para o IPC (check) e para a leitura do arquivo (clean): antes só o
// tipo era conferido, e emoji.tone 99 ou uma lista com números passavam.
function hiddenWhy(key, v) {
    var h = hidden[key];
    if (Array.isArray(h)) {
        if (!Array.isArray(v))
            return "esperava uma lista";
        if (v.length > 500)
            return "lista grande demais (até 500 itens)";
        for (var i = 0; i < v.length; i++)
            if (typeof v[i] !== "string" || v[i].length === 0 || v[i].length > 256)
                return "esperava uma lista de textos";
        return "";
    }
    if (typeof h === "number") {
        if (typeof v !== "number" || !isFinite(v))
            return "esperava um número";
        // O tom de pele do emoji: 0 (nenhum) a 5.
        if (key === "emoji.tone" && (v !== Math.floor(v) || v < 0 || v > 5))
            return "fora da faixa: de 0 a 5";
        return "";
    }
    if (typeof v !== "string" || v.length > 256)
        return "esperava um texto";
    return "";
}

function clean(values) {
    var out = defaults();
    for (var i = 0; i < rows.length; i++)
        out[rows[i].key] = valueOf(values, rows[i].key);
    for (var h in hidden) {
        var v = saved(values, h);
        if (v !== undefined && hiddenWhy(h, v) === "")
            out[h] = Array.isArray(v) ? v.slice() : v;
    }
    if (values !== null && typeof values === "object" && !Array.isArray(values))
        for (var k in values)
            // "__proto__" escrito no JSON trocaria o protótipo do resultado.
            if (Object.prototype.hasOwnProperty.call(values, k) && k !== "__proto__"
                    && !Object.prototype.hasOwnProperty.call(out, k))
                out[k] = values[k];
    // As trocas de atalho são um objeto (o Keybinds.js limpa o conteúdo);
    // qualquer outra coisa ali não vale, como o check já recusa no IPC.
    if (Object.prototype.hasOwnProperty.call(out, "keybinds")
            && (out.keybinds === null || typeof out.keybinds !== "object" || Array.isArray(out.keybinds)))
        delete out.keybinds;
    return out;
}

// O Lua que aplica tudo: hl.config, as animações e a escala dos monitores.
// `changed` (as chaves mexidas nesta sessão) só entra no eval; o ajustes.lua
// é gerado sem ele.
// As folhas (config/hypr/mare/folhas.lua): só quando algo saiu da fábrica ou
// mudou nesta sessão. De fábrica, o folhas.lua já aplicou sozinho.
function folhasCode(values, changed) {
    var custom = Folhas.cleanClasses(saved(values, "workspaces.custom"));
    if (!ours(values, changed, ["workspaces.profiles", "workspaces.follow"]) && custom.length === 0
            && !(changed && changed["workspaces.custom"]))
        return "";
    return Folhas.luaCall(valueOf(values, "workspaces.profiles"), valueOf(values, "workspaces.follow"), custom);
}

function hyprCode(values, changed, suspendThemeBlur) {
    return "hl.config(" + hyprTable(values, changed, suspendThemeBlur) + ")\n"
        + animationCode(values, changed)
        + folhasCode(values, changed)
        + "hl.monitor({ output = \"\", mode = \"preferred\", position = \"auto\", scale = "
        + luaValue(valueOf(values, "hypr.scale")) + " })\n";
}

function hyprLua(values) {
    return "-- Gerado pelos Ajustes do Mk (Super + ,). Não edite: o painel reescreve.\n"
        + hyprCode(values);
}

// Como a máquina dorme de fato: a escolha de power.sleep, se a máquina puder.
// Suspender com o suspend proibido (sleep.conf) vira "nada". Um "hibernar"
// que sobrou de quando o Mk hibernava também: não vira suspender sozinho.
// Sem caps (o mare-caps ainda não respondeu), vale a escolha.
function sleepMode(values, caps) {
    // Uma escolha que não existe não é a de fábrica: é não dormir.
    if (orphan(values, "power.sleep"))
        return "nada";
    var mode = valueOf(values, "power.sleep");
    if (mode === "suspender")
        return caps && caps.sono && caps.sono.canSuspend === false ? "nada" : "suspender";
    return "nada";
}

// O valor salvo de uma linha de escolha não é nenhuma das opções dela: sobrou
// de uma opção que o Mk tirou ("hibernar") ou veio torto do ajustes.json. O
// painel avisa em vez de mostrar a linha sem nada marcado. Olha o valor
// guardado (saved): o valueOf já devolveria o de fábrica no lugar dele.
function orphan(values, key) {
    var r = rowOf(key);
    if (!r || r.ctl !== "choice" || !r.options)
        return false;
    var v = saved(values, key);
    return v !== undefined && !valid(r, v);
}

// O comando de cada jeito de dormir; "" = não dorme.
var sleepCommands = { "suspender": "systemctl suspend" };

function sleepCommand(values, caps) {
    return sleepCommands[sleepMode(values, caps)] || "";
}

// O passo de dormir que um hypridle.conf tem ("" = nenhum). O hibernate é de
// um arquivo antigo: achá-lo faz o syncIdle reescrever sem ele.
function sleepStep(text) {
    var m = /on-timeout = (systemctl (?:suspend|hibernate))\b/.exec(text);
    return m ? m[1] : "";
}

// Um caminho como argumento de um comando do hypridle.conf, que o hypridle
// passa ao sh: entre aspas simples se tiver algo além de letras ASCII,
// números e ./_-+,:@%= (uma pasta pessoal "/home/João Silva" quebraria o
// bloqueio). E "#" vira "##": no hyprlang, "#" sozinho começa um comentário
// e cortaria a linha.
function shellArg(path) {
    var p = String(path);
    if (!/^[A-Za-z0-9_.\/+,:@%=-]+$/.test(p))
        p = "'" + p.replace(/'/g, "'\\''") + "'";
    return p.replace(/#/g, "##");
}

// O hypridle.conf dos Ajustes (Energia). Minutos 0 = aquele passo não acontece.
// Sem brilho para mexer (caps), o passo de escurecer também não; o de dormir
// segue power.sleep. Os minutos vêm do valueOf (um número da faixa da linha),
// e o timeout é sempre um inteiro de pelo menos um segundo: "0" dispararia
// na hora.
function hypridleConf(values, hyprDir, caps) {
    var shell = shellArg(hyprDir.replace(/\/hypr$/, "/shell"));
    var out = "# Gerado pelos Ajustes do Mk (Super + ,), página Energia. Não edite.\n\n"
        + "general {\n"
        + "    lock_cmd = qs -p " + shell + " ipc call mare lock || pidof hyprlock || hyprlock -c " + shellArg(hyprDir + "/hyprlock.conf") + "\n"
        + "    before_sleep_cmd = loginctl lock-session\n"
        + "    after_sleep_cmd = hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'\n"
        + "}\n";
    var qs = "qs -p " + shell + " ipc call mare ";
    var steps = [
        ["idle.dim", "brightnessctl -s set 15%", "brightnessctl -r"],
        ["idle.saver", qs + "saver on", qs + "saver off"],
        ["idle.lock", "loginctl lock-session", ""],
        ["idle.off", "hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })'", "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'"],
        ["idle.suspend", sleepCommand(values, caps), ""]
    ];
    for (var i = 0; i < steps.length; i++) {
        var min = valueOf(values, steps[i][0]);
        if (!min || !steps[i][1] || (steps[i][0] === "idle.dim" && caps && caps.brilho === false))
            continue;
        out += "\nlistener {\n    timeout = " + Math.max(1, Math.round(min * 60)) + "\n    on-timeout = " + steps[i][1] + "\n"
            + (steps[i][2] ? "    on-resume = " + steps[i][2] + "\n" : "") + "}\n";
    }
    return out;
}
