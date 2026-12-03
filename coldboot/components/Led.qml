import QtQuick

// A pinhead indicator lamp sunk into the plastic, with the halo it throws on
// the case around it.
Item {
    id: led

    property color glowColor: "#5ad7ff"
    property real level: 1.0        // 0 dark, 1 full
    property bool pulse: false

    width: 10
    height: 10

    property real beat: 1.0
    SequentialAnimation on beat {
        running: led.pulse
        loops: Animation.Infinite
        alwaysRunToEnd: true
        NumberAnimation { from: 1.0; to: 0.25; duration: 420; easing.type: Easing.InOutQuad }
        NumberAnimation { from: 0.25; to: 1.0; duration: 420; easing.type: Easing.InOutQuad }
        onStopped: led.beat = 1.0
    }

    readonly property real lit: level * (pulse ? beat : 1.0)

    // halo on the surrounding plastic
    Rectangle {
        anchors.centerIn: parent
        width: parent.width * 3.0
        height: width
        radius: width / 2
        opacity: led.lit * 0.2
        gradient: Gradient {
            GradientStop { position: 0.0; color: led.glowColor }
            GradientStop { position: 0.45; color: Qt.rgba(led.glowColor.r, led.glowColor.g, led.glowColor.b, 0.18) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Qt.rgba(led.glowColor.r * 0.25, led.glowColor.g * 0.25, led.glowColor.b * 0.25, 1)
        border.color: "#0b0d0f"
        border.width: Math.max(1, width * 0.12)
        Rectangle {
            anchors.fill: parent
            anchors.margins: parent.width * 0.16
            radius: width / 2
            color: led.glowColor
            opacity: led.lit
        }
    }
}
