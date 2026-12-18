import QtQuick

// Reflexo e borda de uma bolha. A camada visual não recebe eventos.
Rectangle {
    id: bubble
    property color tint: Projects.current ? Projects.accent : Theme.copper
    radius: Math.min(width, height) / 2
    border.width: 1
    border.color: Theme.alpha(Theme.mix(tint, Theme.text, 0.55), 0.65)
    gradient: Gradient {
        GradientStop { position: 0; color: Theme.alpha(Theme.mix(bubble.tint, Theme.text, 0.48), 0.8) }
        GradientStop { position: 0.48; color: Theme.alpha(bubble.tint, 0.72) }
        GradientStop { position: 1; color: Theme.alpha(Theme.mix(bubble.tint, Theme.ground, 0.35), 0.65) }
    }
}
