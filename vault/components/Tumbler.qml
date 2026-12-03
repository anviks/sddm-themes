import QtQuick

// One tumbler ring. Three looks, all driven the same way: the parent sets
// `step` and the ring turns one notch per keystroke.
//
//   style "scale"     a finely graduated band, numbered at the long ticks
//   style "numerals"  bold engraved figures, one per notch
//   style "holes"     a plain collar drilled for a pin wrench
//
// Painted once. Only `rotation` changes while you type, so the cost of all the
// machining detail is paid at startup and never again.
Item {
    id: ring
    property real outerR: 200
    property real innerR: 160
    property int notches: 36            // how far one keystroke turns it
    property int ticks: 0               // graduations drawn; defaults to notches
    property int majorEvery: 0          // every nth tick is long and numbered
    property var glyphs: []
    property string style: "numerals"
    property color base: "#7d8289"
    property string fontFamily: "serif"
    property real step: 0
    property int direction: 1
    property real glyphScale: 1.0
    property real jitter: 0             // degrees of wobble, used when it jams

    readonly property int tickCount: ticks > 0 ? ticks : notches

    width: outerR * 2
    height: outerR * 2

    rotation: step * 360 / notches * direction + jitter
    Behavior on rotation {
        enabled: ring.jitter === 0
        SpringAnimation { spring: 4.2; damping: 0.28; epsilon: 0.05; velocity: 900 }
    }

    Canvas {
        anchors.fill: parent
        antialiasing: true
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var cx = width / 2, cy = height / 2;
            var R = ring.outerR, r = ring.innerR, band = R - r;
            if (band <= 0) return;

            function annulus() {
                ctx.beginPath();
                ctx.arc(cx, cy, R, 0, 2 * Math.PI, false);
                ctx.arc(cx, cy, r, 0, 2 * Math.PI, true);
                ctx.closePath();
            }
            function at(f) { return (r + band * f) / R; }

            // a crowned band: the crown sits just inside the outer edge
            annulus();
            var g = ctx.createRadialGradient(cx, cy, 0, cx, cy, R);
            g.addColorStop(0, Qt.darker(ring.base, 2.6));
            g.addColorStop(at(0.00), Qt.darker(ring.base, 2.6));
            g.addColorStop(at(0.16), Qt.lighter(ring.base, 1.34));
            g.addColorStop(at(0.46), ring.base);
            g.addColorStop(at(0.84), Qt.darker(ring.base, 1.45));
            g.addColorStop(1.00, Qt.darker(ring.base, 3.1));
            ctx.fillStyle = g;
            ctx.fill();

            // engine turning. Concentric hairlines at the limit of what the eye
            // resolves, which is what stops the band reading as a ramp.
            ctx.save();
            annulus();
            ctx.clip();
            var lines = Math.max(18, Math.round(band / 2.2));
            ctx.lineWidth = band / lines;
            for (var t = 0; t < lines; t++) {
                ctx.beginPath();
                ctx.arc(cx, cy, r + band * (t + 0.5) / lines, 0, 2 * Math.PI);
                ctx.strokeStyle = (t % 2) ? "rgba(255,252,244,0.028)" : "rgba(0,0,0,0.05)";
                ctx.stroke();
            }
            ctx.restore();

            // machined edges
            ctx.lineWidth = Math.max(1, band * 0.045);
            ctx.strokeStyle = "rgba(0,0,0,0.75)";
            ctx.beginPath(); ctx.arc(cx, cy, R - ctx.lineWidth / 2, 0, 2 * Math.PI); ctx.stroke();
            ctx.beginPath(); ctx.arc(cx, cy, r + ctx.lineWidth / 2, 0, 2 * Math.PI); ctx.stroke();

            // The collar is turned with a pin wrench, so it is drilled rather
            // than engraved: quiet, next to two rings that are not.
            if (ring.style === "holes") {
                var hrad = band * 0.19, hm = r + band * 0.5;
                for (var q = 0; q < ring.notches; q++) {
                    var qa = q / ring.notches * 2 * Math.PI - Math.PI / 2;
                    var hx = cx + hm * Math.cos(qa), hy = cy + hm * Math.sin(qa);
                    ctx.beginPath();
                    ctx.arc(hx, hy, hrad, 0, 2 * Math.PI);
                    var hg = ctx.createRadialGradient(hx - hrad * 0.45, hy - hrad * 0.45, 0, hx, hy, hrad);
                    hg.addColorStop(0.00, "rgba(8,9,11,0.96)");
                    hg.addColorStop(0.70, "rgba(17,19,22,0.96)");
                    hg.addColorStop(1.00, "rgba(196,202,210,0.5)");
                    ctx.fillStyle = hg;
                    ctx.fill();
                }
                return;
            }

            // graduations
            var n = ring.tickCount;
            var maj = ring.majorEvery;
            var fs = band * (maj > 0 ? 0.37 : 0.46) * ring.glyphScale;
            ctx.font = "600 " + Math.round(fs) + "px '" + ring.fontFamily + "'";
            ctx.textAlign = "center";
            ctx.textBaseline = "middle";

            for (var i = 0; i < n; i++) {
                var a = i / n * 2 * Math.PI - Math.PI / 2;
                var isMajor = maj <= 0 || (i % maj) === 0;

                var t0 = isMajor ? 0.06 : 0.09;
                var t1 = isMajor ? 0.4 : 0.22;
                ctx.lineWidth = Math.max(1, band * (isMajor ? 0.042 : 0.022));
                ctx.strokeStyle = "rgba(8,7,5,0.8)";
                ctx.beginPath();
                ctx.moveTo(cx + (r + band * t0) * Math.cos(a), cy + (r + band * t0) * Math.sin(a));
                ctx.lineTo(cx + (r + band * t1) * Math.cos(a), cy + (r + band * t1) * Math.sin(a));
                ctx.stroke();

                if (!isMajor || ring.glyphs.length === 0) continue;
                var gi = maj > 0 ? Math.round(i / maj) : i;
                var glyph = ring.glyphs[gi % ring.glyphs.length];
                var mid = r + band * (maj > 0 ? 0.71 : 0.56);
                ctx.save();
                ctx.translate(cx + mid * Math.cos(a), cy + mid * Math.sin(a));
                ctx.rotate(a + Math.PI / 2);
                // the lit lip of the cut, then the cut itself
                ctx.fillStyle = "rgba(255,250,236,0.32)";
                ctx.fillText(glyph, 0, fs * 0.07);
                ctx.fillStyle = "rgba(10,9,7,0.88)";
                ctx.fillText(glyph, 0, 0);
                ctx.restore();
            }
        }
    }
}
