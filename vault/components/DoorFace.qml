import QtQuick

// The steel slab itself. The tumblers and the handwheel sit on top of it, so
// all this has to do is look like a thick piece of machined plate: a turned
// lip, and the grooves the rings run in.
Item {
    id: face
    property real doorR: 300
    property var grooves: [0.888, 0.686, 0.538, 0.392]

    width: doorR * 2
    height: doorR * 2

    Canvas {
        anchors.fill: parent
        antialiasing: true
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var c = width / 2, R = face.doorR;

            // plate. Slightly brighter up and to the left to agree with the room,
            // though the overall rake is laid over the whole door afterwards.
            ctx.beginPath();
            ctx.arc(c, c, R, 0, 2 * Math.PI);
            var g = ctx.createRadialGradient(c - R * 0.38, c - R * 0.42, R * 0.04, c, c, R * 1.15);
            g.addColorStop(0.00, "#6a717a");
            g.addColorStop(0.45, "#434950");
            g.addColorStop(0.80, "#2a2e33");
            g.addColorStop(1.00, "#171a1d");
            ctx.fillStyle = g;
            ctx.fill();

            // the lip is a separate band, faced brighter than the web of the door
            ctx.beginPath();
            ctx.arc(c, c, R * 0.998, 0, 2 * Math.PI, false);
            ctx.arc(c, c, R * 0.9, 0, 2 * Math.PI, true);
            ctx.closePath();
            var lg = ctx.createRadialGradient(c, c, R * 0.9, c, c, R * 0.998);
            lg.addColorStop(0.00, "#3f454c");
            lg.addColorStop(0.35, "#777e87");
            lg.addColorStop(0.72, "#5b6168");
            lg.addColorStop(1.00, "#2a2e33");
            ctx.fillStyle = lg;
            ctx.fill();

            // it was faced off on a lathe, so it carries fine turning marks
            ctx.save();
            ctx.beginPath();
            ctx.arc(c, c, R, 0, 2 * Math.PI, false);
            ctx.arc(c, c, R * 0.9, 0, 2 * Math.PI, true);
            ctx.closePath();
            ctx.clip();
            for (var t = 0; t < 46; t++) {
                ctx.beginPath();
                ctx.arc(c, c, R * (0.9 + 0.1 * (t + 0.5) / 46), 0, 2 * Math.PI);
                ctx.lineWidth = R * 0.1 / 46;
                ctx.strokeStyle = (t % 2) ? "rgba(255,252,246,0.035)" : "rgba(0,0,0,0.05)";
                ctx.stroke();
            }
            ctx.restore();

            // outer edge: a bright arris, then the shadow of the throat
            ctx.beginPath();
            ctx.arc(c, c, R * 0.982, 0, 2 * Math.PI);
            ctx.strokeStyle = "rgba(255,244,226,0.22)";
            ctx.lineWidth = R * 0.011;
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(c, c, R * 0.995, 0, 2 * Math.PI);
            ctx.strokeStyle = "rgba(0,0,0,0.8)";
            ctx.lineWidth = R * 0.012;
            ctx.stroke();

            // grooves the rings run in: a black gap with a lit upper edge
            for (var i = 0; i < face.grooves.length; i++) {
                var gr = R * face.grooves[i];
                ctx.beginPath();
                ctx.arc(c, c, gr, 0, 2 * Math.PI);
                ctx.strokeStyle = "rgba(4,4,5,0.96)";
                ctx.lineWidth = R * 0.02;
                ctx.stroke();
                ctx.beginPath();
                ctx.arc(c, c, gr + R * 0.013, 0, 2 * Math.PI);
                ctx.strokeStyle = "rgba(226,220,206,0.1)";
                ctx.lineWidth = R * 0.005;
                ctx.stroke();
            }

            // countersunk screws holding the lip down
            var heads = 40;
            for (var h = 0; h < heads; h++) {
                var a = h / heads * 2 * Math.PI;
                var x = c + R * 0.945 * Math.cos(a), y = c + R * 0.945 * Math.sin(a);
                var hs = R * 0.0115;
                ctx.beginPath();
                ctx.arc(x, y, hs, 0, 2 * Math.PI);
                var hg = ctx.createRadialGradient(x - hs * 0.4, y - hs * 0.4, 0, x, y, hs);
                hg.addColorStop(0, "rgba(186,192,200,0.8)");
                hg.addColorStop(1, "rgba(9,10,12,0.9)");
                ctx.fillStyle = hg;
                ctx.fill();
                ctx.save();
                ctx.translate(x, y);
                ctx.rotate(a * 2.7);
                ctx.fillStyle = "rgba(0,0,0,0.75)";
                ctx.fillRect(-hs * 0.8, -hs * 0.14, hs * 1.6, hs * 0.28);
                ctx.restore();
            }

            // scratches, where something has been dragged across the plate
            var marks = [[0.28, 1.9, 0.42], [0.62, -0.7, 0.2], [0.78, 2.6, 0.16], [0.46, 0.4, 0.3]];
            ctx.lineCap = "round";
            for (var m = 0; m < marks.length; m++) {
                var rr = R * marks[m][0], aa = marks[m][1], sp = marks[m][2];
                ctx.beginPath();
                ctx.arc(c, c, rr, aa, aa + sp);
                ctx.strokeStyle = "rgba(226,222,212,0.07)";
                ctx.lineWidth = Math.max(1, R * 0.003);
                ctx.stroke();
            }

            // where hands have rubbed the plate bright around the handwheel
            ctx.beginPath();
            ctx.arc(c, c, R * 0.392, 0, 2 * Math.PI);
            var wg = ctx.createRadialGradient(c, c, R * 0.3, c, c, R * 0.392);
            wg.addColorStop(0, "rgba(214,206,190,0.0)");
            wg.addColorStop(0.75, "rgba(214,206,190,0.055)");
            wg.addColorStop(1, "rgba(214,206,190,0.0)");
            ctx.fillStyle = wg;
            ctx.fill();
        }
    }
}
