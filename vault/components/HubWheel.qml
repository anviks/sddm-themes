import QtQuick

// The middle of the door: a recess with the combination gauge cut into its
// wall, and the handwheel standing proud of it on a short shaft.
Item {
    id: hub
    property real doorR: 300
    property int span: 24                 // characters the gauge runs to
    property int lit: 0
    property color lampColor: "#ffb347"
    property bool pulse: false
    property real spin: 0
    property string initial: ""
    property string fontFamily: "serif"
    property color brass: "#b8945a"
    property real lightAngle: -2.3

    readonly property real hr: doorR * 0.385
    readonly property real fill: Math.min(1, lit / Math.max(1, span))
    width: hr * 2
    height: hr * 2

    // recess
    Canvas {
        anchors.fill: parent
        antialiasing: true
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var c = width / 2, r = hub.hr;
            var lx = Math.cos(hub.lightAngle), ly = Math.sin(hub.lightAngle);

            // the bowl, darkest where the lamp cannot reach into it
            ctx.beginPath();
            ctx.arc(c, c, r, 0, 2 * Math.PI);
            var g = ctx.createRadialGradient(c - lx * r * 0.5, c - ly * r * 0.5, r * 0.1, c, c, r);
            g.addColorStop(0.00, "#23272c");
            g.addColorStop(0.55, "#131619");
            g.addColorStop(0.92, "#0a0b0d");
            g.addColorStop(1.00, "#30353b");
            ctx.fillStyle = g;
            ctx.fill();

            // gauge channel milled into the wall of the recess
            ctx.beginPath();
            ctx.arc(c, c, r * 0.87, 0, 2 * Math.PI);
            ctx.strokeStyle = "#040405";
            ctx.lineWidth = r * 0.075;
            ctx.stroke();
            ctx.beginPath();
            ctx.arc(c, c, r * 0.912, 0, 2 * Math.PI);
            ctx.strokeStyle = Qt.darker(hub.brass, 1.6);
            ctx.lineWidth = Math.max(1, r * 0.012);
            ctx.stroke();

            // division marks along the gauge
            for (var i = 0; i <= hub.span; i++) {
                var a = i / hub.span * 2 * Math.PI - Math.PI / 2;
                var big = (i % 6) === 0;
                ctx.strokeStyle = big ? "rgba(224,214,192,0.4)" : "rgba(224,214,192,0.17)";
                ctx.lineWidth = Math.max(1, r * (big ? 0.016 : 0.009));
                ctx.beginPath();
                ctx.moveTo(c + r * 0.838 * Math.cos(a), c + r * 0.838 * Math.sin(a));
                ctx.lineTo(c + r * (big ? 0.805 : 0.818) * Math.cos(a), c + r * (big ? 0.805 : 0.818) * Math.sin(a));
                ctx.stroke();
            }
        }
    }

    // the gauge itself: repainted on each keystroke, which is the only thing
    // in the door that has to be
    Canvas {
        id: gauge
        anchors.fill: parent
        antialiasing: true
        property real amount: hub.fill
        property color tint: hub.lampColor
        onAmountChanged: requestPaint()
        onTintChanged: requestPaint()
        onWidthChanged: requestPaint()
        Behavior on amount { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            if (amount <= 0) return;
            var c = width / 2, r = hub.hr;
            var a0 = -Math.PI / 2, a1 = a0 + amount * 2 * Math.PI;
            ctx.lineCap = "round";
            ctx.strokeStyle = Qt.rgba(tint.r, tint.g, tint.b, 0.2);
            ctx.lineWidth = r * 0.145;
            ctx.beginPath(); ctx.arc(c, c, r * 0.87, a0, a1); ctx.stroke();
            ctx.strokeStyle = tint;
            ctx.lineWidth = r * 0.052;
            ctx.beginPath(); ctx.arc(c, c, r * 0.87, a0, a1); ctx.stroke();
            ctx.strokeStyle = Qt.lighter(tint, 1.6);
            ctx.lineWidth = r * 0.018;
            ctx.beginPath(); ctx.arc(c, c, r * 0.87, a0, a1); ctx.stroke();
        }
        opacity: hub.pulse ? pulseFx.value : 1
    }

    QtObject { id: pulseFx; property real value: 1 }
    SequentialAnimation {
        running: hub.pulse
        loops: Animation.Infinite
        onStopped: pulseFx.value = 1
        NumberAnimation { target: pulseFx; property: "value"; to: 0.3; duration: 280; easing.type: Easing.InOutSine }
        NumberAnimation { target: pulseFx; property: "value"; to: 1; duration: 280; easing.type: Easing.InOutSine }
    }

    // the shadow the handwheel drops onto the floor of the recess
    Canvas {
        anchors.fill: parent
        antialiasing: true
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var c = width / 2, r = hub.hr;
            var sx = c - Math.cos(hub.lightAngle) * r * 0.1;
            var sy = c - Math.sin(hub.lightAngle) * r * 0.1;
            ctx.beginPath();
            ctx.arc(sx, sy, r * 0.82, 0, 2 * Math.PI);
            var sg = ctx.createRadialGradient(sx, sy, r * 0.4, sx, sy, r * 0.82);
            sg.addColorStop(0, "rgba(0,0,0,0.6)");
            sg.addColorStop(1, "rgba(0,0,0,0)");
            ctx.fillStyle = sg;
            ctx.fill();
        }
    }

    // handwheel
    Item {
        id: wheel
        anchors.centerIn: parent
        width: hub.hr * 1.66
        height: width
        rotation: hub.spin

        Canvas {
            anchors.fill: parent
            antialiasing: true
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var c = width / 2, r = width / 2;
                var spokes = 5;

                function brassFill(x0, y0, x1, y1) {
                    var bg = ctx.createLinearGradient(x0, y0, x1, y1);
                    bg.addColorStop(0.00, Qt.lighter(hub.brass, 1.55));
                    bg.addColorStop(0.30, Qt.lighter(hub.brass, 1.12));
                    bg.addColorStop(0.58, hub.brass);
                    bg.addColorStop(1.00, Qt.darker(hub.brass, 2.6));
                    return bg;
                }

                // rim
                ctx.beginPath();
                ctx.arc(c, c, r * 0.97, 0, 2 * Math.PI, false);
                ctx.arc(c, c, r * 0.78, 0, 2 * Math.PI, true);
                ctx.closePath();
                ctx.fillStyle = brassFill(c, c - r, c, c + r);
                ctx.fill();
                ctx.lineWidth = Math.max(1, r * 0.018);
                ctx.strokeStyle = "rgba(24,16,6,0.8)";
                ctx.beginPath(); ctx.arc(c, c, r * 0.97, 0, 2 * Math.PI); ctx.stroke();
                ctx.beginPath(); ctx.arc(c, c, r * 0.78, 0, 2 * Math.PI); ctx.stroke();
                // the rim is round, so it keeps a highlight along its crown
                ctx.beginPath();
                ctx.arc(c, c, r * 0.875, 0, 2 * Math.PI);
                ctx.strokeStyle = "rgba(255,245,222,0.26)";
                ctx.lineWidth = r * 0.045;
                ctx.stroke();

                // spokes, tapering out from the boss
                for (var s = 0; s < spokes; s++) {
                    var a = s / spokes * 2 * Math.PI - Math.PI / 2;
                    ctx.save();
                    ctx.translate(c, c);
                    ctx.rotate(a);
                    ctx.beginPath();
                    ctx.moveTo(0, -r * 0.1);
                    ctx.lineTo(r * 0.85, -r * 0.052);
                    ctx.lineTo(r * 0.85, r * 0.052);
                    ctx.lineTo(0, r * 0.1);
                    ctx.closePath();
                    ctx.fillStyle = brassFill(0, -r * 0.1, 0, r * 0.1);
                    ctx.fill();
                    ctx.strokeStyle = "rgba(22,15,6,0.55)";
                    ctx.lineWidth = Math.max(1, r * 0.01);
                    ctx.stroke();
                    ctx.restore();
                }

                // boss
                ctx.beginPath();
                ctx.arc(c, c, r * 0.33, 0, 2 * Math.PI);
                var cg = ctx.createRadialGradient(c - r * 0.14, c - r * 0.16, 0, c, c, r * 0.33);
                cg.addColorStop(0.00, Qt.lighter(hub.brass, 1.6));
                cg.addColorStop(0.55, hub.brass);
                cg.addColorStop(1.00, Qt.darker(hub.brass, 2.4));
                ctx.fillStyle = cg;
                ctx.fill();
                ctx.beginPath();
                ctx.arc(c, c, r * 0.265, 0, 2 * Math.PI);
                ctx.strokeStyle = "rgba(42,28,10,0.55)";
                ctx.lineWidth = Math.max(1, r * 0.014);
                ctx.stroke();
            }
        }

        Text {
            anchors.centerIn: parent
            text: hub.initial
            font.family: hub.fontFamily
            font.weight: Font.Bold
            font.pixelSize: wheel.width * 0.19
            color: "#30210b"
            style: Text.Sunken
            styleColor: Qt.lighter(hub.brass, 1.7)
        }
    }
}
