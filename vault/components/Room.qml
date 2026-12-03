import QtQuick

// The room the door sits in. One hard light high on the left, a steel wall
// that falls away to black on the right, and a concrete floor to stand on.
// Everything else in the scene is lit to agree with this.
Item {
    id: room
    property real lightX: width * 0.22
    property real lightY: height * -0.05
    property real floorY: height * 0.9
    property url grime: ""

    Canvas {
        id: wall
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var w = width, h = height;
            var lx = room.lightX, ly = room.lightY;

            // falloff from the lamp, not from the middle of the screen
            var g = ctx.createRadialGradient(lx, ly, 0, lx, ly, Math.max(w, h) * 1.05);
            g.addColorStop(0.00, "#5c646e");
            g.addColorStop(0.22, "#3b414a");
            g.addColorStop(0.50, "#23272e");
            g.addColorStop(0.78, "#131519");
            g.addColorStop(1.00, "#090a0c");
            ctx.fillStyle = g;
            ctx.fillRect(0, 0, w, h);

            // plate seams. Three of them, at no particular interval: a grid of
            // them is the thing that makes a wall look drawn rather than built.
            var lw = Math.max(1, h * 0.0016);
            function seam(x1, y1, x2, y2) {
                // the lip facing the lamp catches it; the other side is a shadow
                ctx.lineWidth = lw * 2.2;
                ctx.strokeStyle = "rgba(0,0,0,0.6)";
                ctx.beginPath(); ctx.moveTo(x1, y1); ctx.lineTo(x2, y2); ctx.stroke();
                var nx = (y2 - y1), ny = -(x2 - x1), nl = Math.hypot(nx, ny);
                nx /= nl; ny /= nl;
                if ((lx - x1) * nx + (ly - y1) * ny < 0) { nx = -nx; ny = -ny; }
                ctx.lineWidth = lw;
                ctx.strokeStyle = "rgba(255,238,210,0.10)";
                ctx.beginPath();
                ctx.moveTo(x1 + nx * lw * 2, y1 + ny * lw * 2);
                ctx.lineTo(x2 + nx * lw * 2, y2 + ny * lw * 2);
                ctx.stroke();
            }

            var rs = Math.max(1.6, h * 0.0032);
            function rivet(x, y) {
                if (x < -rs || x > w + rs) return;
                ctx.beginPath();
                ctx.arc(x, y, rs, 0, 2 * Math.PI);
                // lit from wherever the lamp is, so the rivets all agree
                var d = Math.hypot(x - lx, y - ly);
                var ox = (lx - x) / d * rs * 0.45, oy = (ly - y) / d * rs * 0.45;
                var rg = ctx.createRadialGradient(x + ox, y + oy, 0, x, y, rs);
                var k = Math.max(0.1, 1 - d / (Math.max(w, h) * 0.85));
                rg.addColorStop(0, "rgba(190,196,205," + (0.3 + 0.5 * k) + ")");
                rg.addColorStop(0.6, "rgba(90,95,102,0.35)");
                rg.addColorStop(1, "rgba(6,7,9,0.85)");
                ctx.fillStyle = rg;
                ctx.fill();
            }

            var vx = [w * 0.072, w * 0.436];
            var hy = [h * 0.655];
            var gap = h * 0.052;
            for (var i = 0; i < vx.length; i++) {
                seam(vx[i], 0, vx[i], room.floorY);
                for (var y = gap * 0.6; y < room.floorY; y += gap) {
                    rivet(vx[i] - gap * 0.34, y);
                    rivet(vx[i] + gap * 0.34, y);
                }
            }
            for (var j = 0; j < hy.length; j++) {
                seam(0, hy[j], w, hy[j]);
                for (var x = gap * 0.6; x < w; x += gap) {
                    rivet(x, hy[j] - gap * 0.34);
                    rivet(x, hy[j] + gap * 0.34);
                }
            }

            // floor
            var fy = room.floorY;
            var fg = ctx.createLinearGradient(0, fy, 0, h);
            fg.addColorStop(0.00, "#1d2024");
            fg.addColorStop(0.35, "#141619");
            fg.addColorStop(1.00, "#08090b");
            ctx.fillStyle = fg;
            ctx.fillRect(0, fy, w, h - fy);

            // the lamp reaches the floor near the wall and nowhere else
            var pg = ctx.createRadialGradient(lx + w * 0.1, fy, 0, lx + w * 0.1, fy, w * 0.5);
            pg.addColorStop(0, "rgba(255,232,196,0.13)");
            pg.addColorStop(1, "rgba(255,232,196,0)");
            ctx.fillStyle = pg;
            ctx.fillRect(0, fy, w, h - fy);

            // skirting: the wall ends in a shadow, the floor starts in a highlight
            ctx.fillStyle = "rgba(0,0,0,0.55)";
            ctx.fillRect(0, fy - h * 0.012, w, h * 0.012);
            ctx.fillStyle = "rgba(226,214,192,0.09)";
            ctx.fillRect(0, fy, w, Math.max(1, h * 0.0018));

            // scuffs, so the floor is not a clean gradient
            ctx.strokeStyle = "rgba(0,0,0,0.3)";
            for (var s = 0; s < 22; s++) {
                var sy = fy + (h - fy) * ((s * 0.3719) % 1);
                var sx = w * ((s * 0.6180) % 1);
                var sl = w * (0.03 + 0.1 * ((s * 0.271) % 1));
                ctx.lineWidth = Math.max(1, h * 0.0012);
                ctx.beginPath(); ctx.moveTo(sx, sy); ctx.lineTo(sx + sl, sy + h * 0.002); ctx.stroke();
            }
        }
    }

    // Streaks that have run down the wall for years. Stretched rather than
    // tiled: it is all low frequency, and a tile seam would read as a seam.
    Image {
        anchors.fill: parent
        source: room.grime
        fillMode: Image.Stretch
        smooth: true
        opacity: 0.45
        visible: room.grime != ""
    }
}
