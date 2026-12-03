import QtQuick

// The tube. Renders `source` to a texture, then puts it through crt.frag:
// barrel distortion, scan lines, aperture grille, phosphor bloom, and the
// tearing and block glitches the login screen asks for by name.
//
// Lives behind a Loader: if the compiled shader is missing or the driver
// refuses it, `failed` fires and Main.qml falls back to flat glass.
Item {
    id: glass

    property Item source: null
    signal failed(string reason)

    // Uniforms. Main.qml animates glitch, tear, roll and brightness; the rest
    // come from theme.conf and stay put.
    property real curvature: 1.0
    property real scanlines: 540
    property real scanDepth: 0.32
    property real maskDepth: 0.22
    property real glow: 0.55
    property real aberration: 0.0016
    property real vignette: 0.45
    property real flicker: 0.03
    property real brightness: 1.0
    property real glitch: 0.0
    property real tear: 0.0
    property real roll: 0.0

    // The shader wants a clock. Qt gives animators one per frame; this is the
    // cheapest way to hand it to a uniform.
    property real time: 0
    NumberAnimation on time {
        running: true
        loops: Animation.Infinite
        from: 0
        to: 3600
        duration: 3600000
    }

    // Full size, drawn under the effect, which is opaque and covers them.
    ShaderEffectSource {
        id: sharp
        z: -1
        sourceItem: glass.source
        hideSource: true
        live: true
        smooth: true
    }

    // The glow. A quarter-size copy is already a blur, so the shader only
    // needs a handful of taps on it instead of a kernel on the sharp one.
    ShaderEffectSource {
        id: soft
        z: -1
        sourceItem: sharp
        live: true
        smooth: true
        textureSize: Qt.size(Math.max(1, Math.round(glass.width / 4)),
                             Math.max(1, Math.round(glass.height / 4)))
    }

    ShaderEffect {
        id: effect
        anchors.fill: parent
        blending: false
        cullMode: ShaderEffect.NoCulling

        property variant src: sharp
        property variant bloomSrc: soft
        property vector2d pixelStep: Qt.vector2d(1 / Math.max(1, glass.width),
                                                 1 / Math.max(1, glass.height))
        property real curvature: glass.curvature
        property real scanlines: glass.scanlines
        property real scanDepth: glass.scanDepth
        property real maskDepth: glass.maskDepth
        property real glow: glass.glow
        property real aberration: glass.aberration
        property real vignette: glass.vignette
        property real flicker: glass.flicker
        property real brightness: glass.brightness
        property real glitch: glass.glitch
        property real tear: glass.tear
        property real roll: glass.roll
        property real time: glass.time

        fragmentShader: "../shaders/crt.frag.qsb"

        onStatusChanged: {
            if (status === ShaderEffect.Error) {
                console.warn("coldboot: CRT shader unavailable:", log);
                glass.failed(String(log));
            }
        }
    }

    // If the shader never gets as far as compiling -- a missing .qsb on some
    // drivers reports nothing at all -- give up and let the flat path draw.
    Timer {
        interval: 4000
        running: true
        onTriggered: if (effect.status !== ShaderEffect.Compiled) {
            console.warn("coldboot: CRT shader did not compile; using flat glass");
            glass.failed("timeout");
        }
    }
}
