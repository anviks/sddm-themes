import QtQuick

// The monitor itself: a moulded plastic case with a recessed tube, vents in
// the chin and four visible screws. The screen hole is left black -- the
// terminal and the glass are drawn into it by Main.qml.
Canvas {
    id: bezel

    // Where the tube sits, in this item's coordinates.
    property real screenX: 0
    property real screenY: 0
    property real screenW: 0
    property real screenH: 0

    property color shell: "#23272b"
    property color trim: "#0e1114"

    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onScreenWChanged: requestPaint()
    onScreenHChanged: requestPaint()

    function roundRect(ctx, x, y, w, h, r) {
        ctx.beginPath();
        ctx.moveTo(x + r, y);
        ctx.lineTo(x + w - r, y);
        ctx.quadraticCurveTo(x + w, y, x + w, y + r);
        ctx.lineTo(x + w, y + h - r);
        ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
        ctx.lineTo(x + r, y + h);
        ctx.quadraticCurveTo(x, y + h, x, y + h - r);
        ctx.lineTo(x, y + r);
        ctx.quadraticCurveTo(x, y, x + r, y);
        ctx.closePath();
    }

    onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        ctx.antialiasing = true;
        var w = width, h = height;
        var r = w * 0.022;

        // --- case ---------------------------------------------------------
        var body = ctx.createLinearGradient(0, 0, 0, h);
        body.addColorStop(0.0, Qt.lighter(shell, 1.35).toString());
        body.addColorStop(0.12, Qt.lighter(shell, 1.1).toString());
        body.addColorStop(0.62, shell.toString());
        body.addColorStop(1.0, Qt.darker(shell, 1.7).toString());
        roundRect(ctx, 0, 0, w, h, r);
        ctx.fillStyle = body;
        ctx.fill();

        // moulding seam running round the case
        roundRect(ctx, w * 0.012, h * 0.016, w * 0.976, h * 0.968, r * 0.85);
        ctx.strokeStyle = "rgba(0,0,0,0.35)";
        ctx.lineWidth = Math.max(1, w * 0.0012);
        ctx.stroke();

        // light along the top edge
        roundRect(ctx, 1, 1, w - 2, h - 2, r);
        ctx.strokeStyle = "rgba(255,255,255,0.07)";
        ctx.lineWidth = Math.max(1, w * 0.0014);
        ctx.stroke();

        // --- tube recess ---------------------------------------------------
        // A lip around the glass, not a plate laid on the case: size it from
        // the plastic actually available on the tightest side, so it stays
        // well inside the case corners instead of cutting across them.
        var free = Math.min(screenX, screenY, w - screenX - screenW);
        var m = Math.max(2, free * 0.45);
        var rr = Math.min(screenW, screenH) * 0.07;
        roundRect(ctx, screenX - m, screenY - m, screenW + 2 * m, screenH + 2 * m, rr + m);
        var rec = ctx.createLinearGradient(0, screenY - m, 0, screenY + screenH + m);
        rec.addColorStop(0, Qt.darker(shell, 1.5).toString());
        rec.addColorStop(0.5, Qt.darker(shell, 1.25).toString());
        rec.addColorStop(1, Qt.darker(shell, 1.75).toString());
        ctx.fillStyle = rec;
        ctx.fill();
        ctx.strokeStyle = "rgba(0,0,0,0.4)";
        ctx.lineWidth = Math.max(1, w * 0.001);
        ctx.stroke();
        // the hole the tube looks out of
        roundRect(ctx, screenX, screenY, screenW, screenH, rr);
        ctx.fillStyle = trim.toString();
        ctx.fill();
        // inner shadow, so the glass sits below the plastic
        ctx.save();
        ctx.clip();
        ctx.strokeStyle = "rgba(0,0,0,0.85)";
        ctx.lineWidth = Math.max(2, w * 0.004);
        roundRect(ctx, screenX, screenY, screenW, screenH, rr);
        ctx.stroke();
        ctx.restore();

        // --- vents in the chin, to the right ---------------------------------
        var chinY = screenY + screenH + m;
        var chinH = h - chinY;
        if (chinH > h * 0.04) {
            var slotH = Math.max(2, chinH * 0.1);
            var slotW = w * 0.075;
            var gap = slotH * 1.9;
            var vx = w - w * 0.055 - slotW;
            var vy = chinY + chinH * 0.3;
            for (var i = 0; i < 3; i++) {
                roundRect(ctx, vx, vy + i * gap, slotW, slotH, slotH / 2);
                ctx.fillStyle = "rgba(0,0,0,0.55)";
                ctx.fill();
                ctx.strokeStyle = "rgba(255,255,255,0.05)";
                ctx.lineWidth = 1;
                ctx.stroke();
            }
        }

        // --- screws ---------------------------------------------------------
        var sr = Math.max(3, w * 0.0055);
        var inset = w * 0.022;
        var pts = [[inset, inset], [w - inset, inset], [inset, h - inset], [w - inset, h - inset]];
        for (var p = 0; p < pts.length; p++) {
            var x = pts[p][0], y = pts[p][1];
            ctx.beginPath();
            ctx.arc(x, y, sr, 0, 2 * Math.PI);
            var sg = ctx.createRadialGradient(x - sr * 0.4, y - sr * 0.4, 0, x, y, sr);
            sg.addColorStop(0, "rgba(150,158,166,0.5)");
            sg.addColorStop(1, "rgba(8,9,11,0.9)");
            ctx.fillStyle = sg;
            ctx.fill();
            ctx.strokeStyle = "rgba(0,0,0,0.6)";
            ctx.lineWidth = 1;
            ctx.stroke();
            // cross head
            ctx.strokeStyle = "rgba(0,0,0,0.75)";
            ctx.lineWidth = Math.max(1, sr * 0.28);
            ctx.beginPath();
            ctx.moveTo(x - sr * 0.55, y); ctx.lineTo(x + sr * 0.55, y);
            ctx.moveTo(x, y - sr * 0.55); ctx.lineTo(x, y + sr * 0.55);
            ctx.stroke();
        }
    }
}
