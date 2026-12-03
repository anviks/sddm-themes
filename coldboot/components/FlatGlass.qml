import QtQuick

// What the tube looks like when the shader is not available: no curvature, but
// still scan lines, a phosphor halo, a vignette and a sheen on the glass. The
// content draws itself underneath; this only adds the overlays.
Item {
    id: flat

    property Item source: null
    property real glow: 0.45
    property real scanDepth: 0.3

    // Phosphor halo: the same picture at a third of the size, drawn back on
    // top. On a black screen a blurred copy reads as glow.
    ShaderEffectSource {
        anchors.fill: parent
        sourceItem: flat.source
        hideSource: false
        live: true
        smooth: true
        opacity: flat.glow
        textureSize: Qt.size(Math.max(1, Math.round(flat.width / 3)),
                             Math.max(1, Math.round(flat.height / 3)))
    }

    Canvas {
        id: scan
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var step = Math.max(2, Math.round(height / 360));
            ctx.fillStyle = "rgba(0,0,0," + flat.scanDepth.toFixed(3) + ")";
            for (var y = 0; y < height; y += step) {
                ctx.fillRect(0, y, width, Math.max(1, step / 2));
            }
        }
    }

    Canvas {
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var w = width, h = height;

            // corner falloff
            var v = ctx.createRadialGradient(w / 2, h / 2, Math.min(w, h) * 0.38,
                                             w / 2, h / 2, Math.max(w, h) * 0.72);
            v.addColorStop(0, "rgba(0,0,0,0)");
            v.addColorStop(1, "rgba(0,0,0,0.8)");
            ctx.fillStyle = v;
            ctx.fillRect(0, 0, w, h);

            // the glass itself, catching the light from the upper left
            var s = ctx.createRadialGradient(w * 0.3, h * 0.22, 0, w * 0.3, h * 0.22, w * 0.55);
            s.addColorStop(0, "rgba(190,230,255,0.05)");
            s.addColorStop(1, "rgba(190,230,255,0)");
            ctx.fillStyle = s;
            ctx.fillRect(0, 0, w, h);
        }
    }
}
