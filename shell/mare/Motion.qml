pragma Singleton
import QtQuick
import Quickshell

// Tokens de movimento. Os painéis seguem o comportamento da ilha do Ryoku
// (orpheus): abrem rápido e assentam, fecham acelerando, e deslizam até o item
// clicado com um leve passar do ponto. Os detalhes usam a curva do perfil.
Singleton {
    // Velocidade escolhida nos Ajustes: 0.7 rápido, 1 normal, 1.4 calmo, 0 sem.
    // O mesmo número escala as animações do Hyprland (SettingsSchema.js).
    readonly property real speed: Settings.get("motion.speed")

    // Os perfis (issue 15). Reduzido: o ajuste "Reduzir movimento", ou a
    // velocidade "sem". Nele nada se mexe sozinho e nada passa do ponto, mas
    // as transições (abrir, fechar, trocar) continuam: são o retorno do que
    // se fez. `decorative`: pode haver enfeite que se mexe sozinho (a onda
    // do som, um pulso, o cursor piscando); não no reduzido nem no modo jogo
    // (Modes.qml), que quer a máquina para o jogo.
    readonly property bool reduced: Settings.get("motion.reduce") === true || speed === 0
    readonly property bool decorative: !reduced && !Modes.game

    readonly property int fast: Math.round(120 * speed)
    readonly property int base: Math.round(260 * speed)
    readonly property int slow: Math.round(420 * speed)
    readonly property int contentDelay: Math.round(30 * speed)
    readonly property int content: Math.round(140 * speed)

    // Curva do perfil codexmark: cubic-bezier(.215, .61, .355, 1).
    readonly property var curve: [0.215, 0.61, 0.355, 1, 1, 1]

    // Painel abrindo / fechando.
    readonly property int enter: Math.round(400 * speed)
    readonly property var enterCurve: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property int exit: Math.round(300 * speed)
    readonly property var exitCurve: [0.3, 0, 0.8, 0.15, 1, 1]

    // Painel indo de um item da ilha a outro (passa um pouco do ponto e volta).
    // Reduzido: chega sem passar do ponto.
    readonly property int spatial: Math.round(500 * speed)
    readonly property var spatialCurve: reduced ? [0.2, 0, 0, 1, 1, 1] : [0.38, 1.21, 0.22, 1, 1, 1]
}
