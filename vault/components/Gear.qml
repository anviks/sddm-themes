import QtQuick

// A cast gear with spoked windows. Painted once; spin it by setting `rotation`.
Item {
    id: gear
    property int teeth: 24
    property real radius: 100
    property int spokes: 5
    property color metal: "#9c7a45"
    property color shade: "#3a2914"

    width: radius * 2
    height: radius * 2

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var cx = width / 2, cy = height / 2, r = gear.radius;
            var depth = r * Math.min(0.14, 2.2 / gear.teeth * 1.6);
            var ro = r, ri = r - depth;
            var n = gear.teeth, step = 2 * Math.PI / n;

            // toothed outline
            ctx.beginPath();
            for (var i = 0; i < n; i++) {
                var a = i * step;
                var pts = [[ri, a], [ri, a + step * 0.12], [ro, a + step * 0.30],
                           [ro, a + step * 0.52], [ri, a + step * 0.70], [ri, a + step]];
                for (var j = 0; j < pts.length; j++) {
                    var x = cx + pts[j][0] * Math.cos(pts[j][1]);
                    var y = cy + pts[j][0] * Math.sin(pts[j][1]);
                    if (i === 0 && j === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                }
            }
            ctx.closePath();
            var g = ctx.createRadialGradient(cx - r * 0.35, cy - r * 0.35, r * 0.05, cx, cy, r * 1.05);
            g.addColorStop(0, Qt.lighter(gear.metal, 1.45));
            g.addColorStop(0.55, gear.metal);
            g.addColorStop(1, gear.shade);
            ctx.fillStyle = g;
            ctx.fill();
            ctx.lineWidth = Math.max(1, r * 0.012);
            ctx.strokeStyle = "rgba(0,0,0,0.55)";
            ctx.stroke();

            // rim groove
            ctx.beginPath();
            ctx.arc(cx, cy, ri * 0.9, 0, 2 * Math.PI);
            ctx.strokeStyle = "rgba(0,0,0,0.35)";
            ctx.lineWidth = Math.max(1, r * 0.02);
            ctx.stroke();

            // spoke windows (cut through so the wall shows behind)
            ctx.globalCompositeOperation = "destination-out";
            var rin = ri * 0.82, rhub = r * 0.3;
            var gap = 0.16;
            for (var k = 0; k < gear.spokes; k++) {
                var s0 = k / gear.spokes * 2 * Math.PI + gap;
                var s1 = (k + 1) / gear.spokes * 2 * Math.PI - gap;
                ctx.beginPath();
                ctx.arc(cx, cy, rin, s0, s1, false);
                ctx.arc(cx, cy, rhub, s1 - gap * 0.9, s0 + gap * 0.9, true);
                ctx.closePath();
                ctx.fill();
            }
            ctx.globalCompositeOperation = "source-over";

            // hub and axle
            ctx.beginPath();
            ctx.arc(cx, cy, r * 0.22, 0, 2 * Math.PI);
            var hg = ctx.createRadialGradient(cx - r * 0.06, cy - r * 0.06, 0, cx, cy, r * 0.22);
            hg.addColorStop(0, Qt.lighter(gear.metal, 1.3));
            hg.addColorStop(1, gear.shade);
            ctx.fillStyle = hg;
            ctx.fill();
            ctx.beginPath();
            ctx.arc(cx, cy, r * 0.08, 0, 2 * Math.PI);
            ctx.fillStyle = "#120e0a";
            ctx.fill();
        }
    }
}
