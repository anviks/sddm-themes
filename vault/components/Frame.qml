import QtQuick

// The fixed surround the door hangs in: the bezel cast into the wall, the
// sockets the bolts shoot into, and the two hinge barrels on the left that the
// door actually swings on.
Item {
    id: frame
    property real doorR: 300
    property int bolts: 8
    property color brass: "#b8945a"
    property real lightAngle: -2.3     // radians, towards the lamp
    property string legend: ""
    property string serial: ""
    property string fontFamily: "serif"

    width: doorR * 2.9
    height: doorR * 2.9

    Canvas {
        anchors.fill: parent
        antialiasing: true
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var c = width / 2, R = frame.doorR;
            var outer = R * 1.2, inner = R * 1.005;
            var lx = Math.cos(frame.lightAngle), ly = Math.sin(frame.lightAngle);

            // the whole assembly throws a shadow away from the lamp, so the
            // shadow is offset rather than a ring around everything
            var sx = c - lx * R * 0.13, sy = c - ly * R * 0.13;
            ctx.beginPath();
            ctx.arc(sx, sy, outer + R * 0.16, 0, 2 * Math.PI);
            var sh = ctx.createRadialGradient(sx, sy, outer * 0.9, sx, sy, outer + R * 0.16);
            sh.addColorStop(0, "rgba(0,0,0,0.72)");
            sh.addColorStop(0.6, "rgba(0,0,0,0.34)");
            sh.addColorStop(1, "rgba(0,0,0,0)");
            ctx.fillStyle = sh;
            ctx.fill();


            // bezel body
            ctx.beginPath();
            ctx.arc(c, c, outer, 0, 2 * Math.PI, false);
            ctx.arc(c, c, inner, 0, 2 * Math.PI, true);
            ctx.closePath();
            var g = ctx.createRadialGradient(c, c, inner, c, c, outer);
            g.addColorStop(0.00, "#07080a");
            g.addColorStop(0.07, "#262a2f");
            g.addColorStop(0.34, "#4e545c");
            g.addColorStop(0.76, "#2f3338");
            g.addColorStop(1.00, "#0d0f11");
            ctx.fillStyle = g;
            ctx.fill();

            // rake the bezel: bright towards the lamp, dead on the far side
            ctx.save();
            ctx.beginPath();
            ctx.arc(c, c, outer, 0, 2 * Math.PI, false);
            ctx.arc(c, c, inner, 0, 2 * Math.PI, true);
            ctx.closePath();
            ctx.clip();
            var lg = ctx.createLinearGradient(c + lx * outer, c + ly * outer, c - lx * outer, c - ly * outer);
            lg.addColorStop(0.00, "rgba(255,238,208,0.2)");
            lg.addColorStop(0.35, "rgba(255,238,208,0.04)");
            lg.addColorStop(0.60, "rgba(0,0,0,0.18)");
            lg.addColorStop(1.00, "rgba(0,0,0,0.62)");
            ctx.fillStyle = lg;
            ctx.fillRect(0, 0, width, height);
            ctx.restore();


            // sockets the bolts shoot into
            for (var b = 0; b < frame.bolts; b++) {
                var a = b / frame.bolts * 2 * Math.PI - Math.PI / 2 + Math.PI / frame.bolts;
                ctx.save();
                ctx.translate(c, c);
                ctx.rotate(a + Math.PI / 2);
                var sw = R * 0.11, sd = R * 0.2;
                ctx.fillStyle = "#050607";
                ctx.fillRect(-sw / 2, -R * 1.185, sw, sd);
                // a chamfer round the mouth of each socket
                ctx.strokeStyle = "rgba(255,240,212,0.16)";
                ctx.lineWidth = Math.max(1, R * 0.0045);
                ctx.beginPath();
                ctx.moveTo(-sw / 2, -R * 1.185 + sd);
                ctx.lineTo(-sw / 2, -R * 1.185);
                ctx.lineTo(sw / 2, -R * 1.185);
                ctx.stroke();
                ctx.strokeStyle = "rgba(0,0,0,0.8)";
                ctx.beginPath();
                ctx.moveTo(sw / 2, -R * 1.185);
                ctx.lineTo(sw / 2, -R * 1.185 + sd);
                ctx.stroke();
                ctx.restore();
            }


            // The name of the machine, cut into the bezel over the door, and a
            // works number under it. Letters are set one at a time along the arc
            // so the spacing comes out of the metrics rather than a guess.
            function arcText(s, radius, topSide, size, tracking, alpha, maxArc) {
                if (!s) return;
                s = s.toUpperCase();
                var adv, total, guard = 0;
                do {
                    ctx.font = "500 " + Math.round(size) + "px '" + frame.fontFamily + "'";
                    adv = []; total = 0;
                    for (var i = 0; i < s.length; i++) {
                        var aw = ctx.measureText(s.charAt(i)).width + tracking * size;
                        adv.push(aw); total += aw;
                    }
                    if (total / radius <= maxArc) break;
                    size *= 0.9;
                } while (++guard < 12);

                ctx.textAlign = "center";
                ctx.textBaseline = "middle";
                var dir = topSide ? 1 : -1;
                var a = (topSide ? -Math.PI / 2 : Math.PI / 2) - dir * (total / radius) / 2;
                for (var k = 0; k < s.length; k++) {
                    var ac = a + dir * (adv[k] / 2) / radius;
                    ctx.save();
                    ctx.translate(c + radius * Math.cos(ac), c + radius * Math.sin(ac));
                    ctx.rotate(ac + dir * Math.PI / 2);
                    ctx.fillStyle = "rgba(255,250,238," + (alpha * 0.55) + ")";
                    ctx.fillText(s.charAt(k), 0, size * 0.08);
                    ctx.fillStyle = "rgba(5,5,6," + alpha + ")";
                    ctx.fillText(s.charAt(k), 0, 0);
                    ctx.restore();
                    a += dir * adv[k] / radius;
                }
            }
            arcText(frame.legend, R * 1.105, true, R * 0.072, 0.34, 0.88, 0.62);
            arcText(frame.serial, R * 1.11, false, R * 0.038, 0.42, 0.6, 0.6);

            // rivets round the outer edge, each lit from the lamp side
            var rivets = 44;
            for (var i = 0; i < rivets; i++) {
                var ra = (i + 0.5) / rivets * 2 * Math.PI;
                var rx = c + outer * 0.945 * Math.cos(ra), ry = c + outer * 0.945 * Math.sin(ra);
                var rs = R * 0.019;
                var k = 0.5 + 0.5 * (Math.cos(ra) * lx + Math.sin(ra) * ly);
                ctx.beginPath();
                ctx.arc(rx, ry, rs, 0, 2 * Math.PI);
                var rg = ctx.createRadialGradient(rx + lx * rs * 0.45, ry + ly * rs * 0.45, 0, rx, ry, rs);
                rg.addColorStop(0, Qt.rgba(0.66 * k + 0.1, 0.68 * k + 0.1, 0.72 * k + 0.11, 1));
                rg.addColorStop(1, "#0b0d0f");
                ctx.fillStyle = rg;
                ctx.fill();
            }

            // brass seal ring round the lip, worn through where the light hits
            ctx.beginPath();
            ctx.arc(c, c, outer - R * 0.012, 0, 2 * Math.PI);
            var bgr = ctx.createLinearGradient(c + lx * outer, c + ly * outer, c - lx * outer, c - ly * outer);
            bgr.addColorStop(0, Qt.lighter(frame.brass, 1.25));
            bgr.addColorStop(0.42, Qt.darker(frame.brass, 2.2));
            bgr.addColorStop(1, Qt.darker(frame.brass, 5.0));
            ctx.strokeStyle = bgr;
            ctx.lineWidth = Math.max(1, R * 0.011);
            ctx.stroke();


            // Hinge barrels, straddling the edge of the bezel on the side the
            // door swings from. Without them nothing explains the swing.
            function hinge(ang) {
                var bw = R * 0.33, bh = R * 0.125;
                ctx.save();
                ctx.translate(c + Math.cos(ang) * (outer + R * 0.03), c + Math.sin(ang) * (outer + R * 0.03));
                ctx.rotate(ang);
                // shadow on the wall behind it
                ctx.fillStyle = "rgba(0,0,0,0.45)";
                ctx.fillRect(-bw * 0.52, -bh * 0.58 + bh * 0.2, bw, bh * 1.16);
                // the knuckle stack
                var bg2 = ctx.createLinearGradient(0, -bh / 2, 0, bh / 2);
                bg2.addColorStop(0.00, "#0e1013");
                bg2.addColorStop(0.20, "#4b525a");
                bg2.addColorStop(0.42, "#2b3036");
                bg2.addColorStop(0.78, "#16181b");
                bg2.addColorStop(1.00, "#0a0b0d");
                ctx.fillStyle = bg2;
                ctx.fillRect(-bw * 0.52, -bh / 2, bw, bh);
                for (var kn = 1; kn < 3; kn++) {
                    var kx = -bw * 0.52 + bw * kn / 3;
                    ctx.fillStyle = "rgba(0,0,0,0.55)";
                    ctx.fillRect(kx - bw * 0.012, -bh / 2, bw * 0.024, bh);
                }
                // the pin, proud of each end
                for (var e = 0; e < 2; e++) {
                    var ex = -bw * 0.52 + (bw - bh * 0.22) * e;
                    ctx.beginPath();
                    ctx.ellipse(ex, -bh * 0.56, bh * 0.22, bh * 1.12);
                    ctx.fillStyle = e ? "#111316" : "#2a2f35";
                    ctx.fill();
                }
                ctx.strokeStyle = "rgba(0,0,0,0.75)";
                ctx.lineWidth = Math.max(1, R * 0.004);
                ctx.strokeRect(-bw * 0.52, -bh / 2, bw, bh);
                ctx.restore();
            }
            hinge(Math.PI * 0.75);
            hinge(Math.PI * 1.25);

            // the throat: the gap the door sits in, black all the way round
            ctx.beginPath();
            ctx.arc(c, c, inner + R * 0.008, 0, 2 * Math.PI);
            ctx.strokeStyle = "#030304";
            ctx.lineWidth = R * 0.03;
            ctx.stroke();
        }
    }
}
