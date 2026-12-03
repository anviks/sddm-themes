import QtQuick

// The gearbox. One housing bolted to the wall with a glazed inspection port in
// it, and the gear train turning behind the glass: a detail you notice, rather
// than loose cogs floating on the background.
Item {
    id: box
    property real size: 220
    property real drive: 0             // gear train position, in teeth
    property color brass: "#b8945a"
    property real lightAngle: -2.3

    width: size
    height: size * 0.92
    clip: false

    readonly property real pr: size * 0.3     // porthole radius
    readonly property real px: size * 0.5
    readonly property real py: height * 0.5

    // the shadow it throws on the wall
    Canvas {
        anchors.fill: parent
        anchors.margins: -box.size * 0.22
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var m = box.size * 0.22;
            var ox = -Math.cos(box.lightAngle) * box.size * 0.07;
            var oy = -Math.sin(box.lightAngle) * box.size * 0.07;
            for (var i = 6; i >= 1; i--) {
                var e = m * i / 6;
                ctx.fillStyle = "rgba(0,0,0,0.1)";
                ctx.fillRect(m - e + ox, m - e + oy, box.width + e * 2, box.height + e * 2);
            }
        }
    }

    Item {
        id: plate
        anchors.fill: parent
        clip: true

        // what is going on behind the glass
        Gear {
            id: g1
            radius: box.pr * 0.72; teeth: 22; spokes: 5
            metal: box.brass; shade: Qt.darker(box.brass, 3.2)
            x: box.px - box.pr * 0.3 - radius
            y: box.py - box.pr * 0.22 - radius
            rotation: box.drive * 360 / teeth
        }
        Gear {
            radius: box.pr * 0.46; teeth: 14; spokes: 4
            metal: "#878d94"; shade: "#1f2226"
            readonly property real d: box.pr * (0.72 + 0.46 - 0.09)
            x: g1.x + g1.radius + d * Math.cos(0.72) - radius
            y: g1.y + g1.radius + d * Math.sin(0.72) - radius
            rotation: -box.drive * 360 / teeth + 8
        }

        // housing, with the port punched out of it so the gears show through
        Canvas {
            anchors.fill: parent
            antialiasing: true
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var w = width, h = height, rad = box.size * 0.045;
                var lx = Math.cos(box.lightAngle), ly = Math.sin(box.lightAngle);

                // plate, minus the hole
                ctx.beginPath();
                ctx.moveTo(rad, 0);
                ctx.arcTo(w, 0, w, h, rad);
                ctx.arcTo(w, h, 0, h, rad);
                ctx.arcTo(0, h, 0, 0, rad);
                ctx.arcTo(0, 0, w, 0, rad);
                ctx.closePath();
                ctx.arc(box.px, box.py, box.pr, 2 * Math.PI, 0, true);
                var g = ctx.createLinearGradient(box.px + lx * w * 0.6, box.py + ly * h * 0.6,
                                                 box.px - lx * w * 0.6, box.py - ly * h * 0.6);
                g.addColorStop(0.00, "#656d76");
                g.addColorStop(0.42, "#3d434a");
                g.addColorStop(1.00, "#191c20");
                ctx.fillStyle = g;
                ctx.fill();

                // the inside edge of the port, cut through thick plate
                ctx.beginPath();
                ctx.arc(box.px, box.py, box.pr + box.size * 0.012, 0, 2 * Math.PI);
                ctx.strokeStyle = "rgba(0,0,0,0.75)";
                ctx.lineWidth = box.size * 0.024;
                ctx.stroke();

                // brass bezel ring holding the glass in
                ctx.beginPath();
                ctx.arc(box.px, box.py, box.pr + box.size * 0.03, 0, 2 * Math.PI);
                var bg = ctx.createLinearGradient(box.px + lx * box.pr, box.py + ly * box.pr,
                                                  box.px - lx * box.pr, box.py - ly * box.pr);
                bg.addColorStop(0, Qt.lighter(box.brass, 1.5));
                bg.addColorStop(0.5, box.brass);
                bg.addColorStop(1, Qt.darker(box.brass, 2.8));
                ctx.strokeStyle = bg;
                ctx.lineWidth = box.size * 0.036;
                ctx.stroke();

                // bezel screws
                for (var i = 0; i < 8; i++) {
                    var a = i / 8 * 2 * Math.PI + 0.39;
                    var sx = box.px + (box.pr + box.size * 0.03) * Math.cos(a);
                    var sy = box.py + (box.pr + box.size * 0.03) * Math.sin(a);
                    var ss = box.size * 0.011;
                    ctx.beginPath();
                    ctx.arc(sx, sy, ss, 0, 2 * Math.PI);
                    ctx.fillStyle = "rgba(28,19,7,0.75)";
                    ctx.fill();
                }

                // corner bolts holding the housing to the wall
                var inset = box.size * 0.052;
                var pts = [[inset, inset], [w - inset, inset], [inset, h - inset], [w - inset, h - inset]];
                for (var p = 0; p < pts.length; p++) {
                    var bx = pts[p][0], by = pts[p][1], bs = box.size * 0.022;
                    ctx.beginPath();
                    ctx.arc(bx, by, bs, 0, 2 * Math.PI);
                    var rg = ctx.createRadialGradient(bx + lx * bs * 0.4, by + ly * bs * 0.4, 0, bx, by, bs);
                    rg.addColorStop(0, "#8d939b");
                    rg.addColorStop(1, "#0d0f11");
                    ctx.fillStyle = rg;
                    ctx.fill();
                    ctx.save();
                    ctx.translate(bx, by);
                    ctx.rotate(p * 1.1);
                    ctx.fillStyle = "rgba(0,0,0,0.7)";
                    ctx.fillRect(-bs * 0.75, -bs * 0.13, bs * 1.5, bs * 0.26);
                    ctx.restore();
                }

                // edges of the plate
                ctx.beginPath();
                ctx.moveTo(rad, 0);
                ctx.arcTo(w, 0, w, h, rad);
                ctx.arcTo(w, h, 0, h, rad);
                ctx.arcTo(0, h, 0, 0, rad);
                ctx.arcTo(0, 0, w, 0, rad);
                ctx.closePath();
                ctx.strokeStyle = "rgba(0,0,0,0.65)";
                ctx.lineWidth = Math.max(1, box.size * 0.008);
                ctx.stroke();
            }
        }

        // glass: a little dirt, and one hard reflection of the lamp
        Canvas {
            anchors.fill: parent
            antialiasing: true
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var lx = Math.cos(box.lightAngle), ly = Math.sin(box.lightAngle);
                ctx.save();
                ctx.beginPath();
                ctx.arc(box.px, box.py, box.pr, 0, 2 * Math.PI);
                ctx.clip();
                // everything behind glass loses contrast
                ctx.fillStyle = "rgba(26,30,36,0.26)";
                ctx.fillRect(0, 0, width, height);
                // the lamp, smeared across the curve of the glass
                ctx.save();
                ctx.translate(box.px + lx * box.pr * 0.42, box.py + ly * box.pr * 0.42);
                ctx.rotate(box.lightAngle + Math.PI / 2);
                ctx.scale(1, 0.34);
                var gg = ctx.createRadialGradient(0, 0, 0, 0, 0, box.pr * 0.95);
                gg.addColorStop(0, "rgba(255,243,222,0.34)");
                gg.addColorStop(0.55, "rgba(255,243,222,0.08)");
                gg.addColorStop(1, "rgba(255,243,222,0)");
                ctx.fillStyle = gg;
                ctx.beginPath();
                ctx.arc(0, 0, box.pr * 0.95, 0, 2 * Math.PI);
                ctx.fill();
                ctx.restore();
                ctx.restore();
            }
        }
    }
}
