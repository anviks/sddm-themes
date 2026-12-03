import QtQuick

// One of the moulded buttons in the chin of the case: "power", "restart" or
// "sleep". The label only shows when you are near it, the way a silkscreen
// legend only shows when the light catches it.
Item {
    id: btn

    property string kind: "power"
    property string label: ""
    property string fontFamily: "monospace"
    property color face: "#2c3136"
    property color legend: "#9fb3bd"
    signal clicked()

    width: 44
    height: 26

    readonly property bool hot: mouse.containsMouse

    Rectangle {
        id: cap
        anchors.fill: parent
        radius: height * 0.3
        gradient: Gradient {
            GradientStop { position: 0.0; color: mouse.pressed ? Qt.darker(btn.face, 1.3) : Qt.lighter(btn.face, 1.35) }
            GradientStop { position: 0.55; color: btn.face }
            GradientStop { position: 1.0; color: Qt.darker(btn.face, 1.6) }
        }
        border.color: Qt.rgba(0, 0, 0, 0.6)
        border.width: 1
        y: mouse.pressed ? 1 : 0
    }

    Canvas {
        anchors.fill: cap
        antialiasing: true
        property bool hot: btn.hot
        onHotChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var cx = width / 2, cy = height / 2;
            var ir = Math.min(width, height) * 0.26;
            ctx.strokeStyle = btn.hot ? Qt.lighter(btn.legend, 1.3).toString() : btn.legend.toString();
            ctx.fillStyle = ctx.strokeStyle;
            ctx.lineWidth = Math.max(1.3, ir * 0.3);
            ctx.lineCap = "round";
            if (btn.kind === "power") {
                ctx.beginPath();
                ctx.arc(cx, cy + ir * 0.1, ir, -Math.PI / 2 + 0.65, -Math.PI / 2 - 0.65 + 2 * Math.PI);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(cx, cy - ir * 1.1);
                ctx.lineTo(cx, cy - ir * 0.1);
                ctx.stroke();
            } else if (btn.kind === "restart") {
                ctx.beginPath();
                ctx.arc(cx, cy, ir, -Math.PI * 0.35, Math.PI * 1.4);
                ctx.stroke();
                var ax = cx + ir * Math.cos(-Math.PI * 0.35), ay = cy + ir * Math.sin(-Math.PI * 0.35);
                ctx.beginPath();
                ctx.moveTo(ax + ir * 0.5, ay);
                ctx.lineTo(ax - ir * 0.15, ay - ir * 0.5);
                ctx.lineTo(ax - ir * 0.15, ay + ir * 0.35);
                ctx.closePath();
                ctx.fill();
            } else {
                ctx.beginPath();
                ctx.arc(cx, cy, ir, 0, 2 * Math.PI);
                ctx.fill();
                ctx.globalCompositeOperation = "destination-out";
                ctx.beginPath();
                ctx.arc(cx + ir * 0.5, cy - ir * 0.35, ir * 0.9, 0, 2 * Math.PI);
                ctx.fill();
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: btn.height * 0.22
        text: btn.label
        font.family: btn.fontFamily
        font.pixelSize: btn.height * 0.42
        color: btn.legend
        opacity: btn.hot ? 0.95 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
