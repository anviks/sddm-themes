import QtQuick

// Round brass push-button with a drawn icon: "power", "restart" or "sleep".
Item {
    id: btn
    property string kind: "power"
    property string label: ""
    property string fontFamily: "serif"
    property color brass: "#b8945a"
    signal clicked()

    width: 48
    height: 48

    readonly property bool hot: mouse.containsMouse || activeFocus

    Canvas {
        id: face
        anchors.fill: parent
        antialiasing: true
        property bool pressed: mouse.pressed
        onPressedChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var c = width / 2, r = width / 2 - 2;
            ctx.beginPath();
            ctx.arc(c, c, r, 0, 2 * Math.PI);
            var g = ctx.createRadialGradient(c - r * 0.4, c - r * 0.4, 0, c, c, r);
            g.addColorStop(0, pressed ? Qt.darker(btn.brass, 1.2) : Qt.lighter(btn.brass, 1.4));
            g.addColorStop(1, Qt.darker(btn.brass, 2.2));
            ctx.fillStyle = g;
            ctx.fill();
            ctx.lineWidth = 1.5;
            ctx.strokeStyle = "rgba(0,0,0,0.6)";
            ctx.stroke();

            ctx.strokeStyle = "rgba(35,24,10,0.9)";
            ctx.fillStyle = "rgba(35,24,10,0.9)";
            ctx.lineWidth = Math.max(1.5, r * 0.11);
            ctx.lineCap = "round";
            var ir = r * 0.42;
            if (btn.kind === "power") {
                ctx.beginPath();
                ctx.arc(c, c + ir * 0.08, ir, -Math.PI / 2 + 0.7, -Math.PI / 2 - 0.7 + 2 * Math.PI);
                ctx.stroke();
                ctx.beginPath();
                ctx.moveTo(c, c - ir * 1.05);
                ctx.lineTo(c, c - ir * 0.1);
                ctx.stroke();
            } else if (btn.kind === "restart") {
                ctx.beginPath();
                ctx.arc(c, c, ir, -Math.PI * 0.35, Math.PI * 1.45);
                ctx.stroke();
                var ax = c + ir * Math.cos(-Math.PI * 0.35), ay = c + ir * Math.sin(-Math.PI * 0.35);
                ctx.beginPath();
                ctx.moveTo(ax + ir * 0.45, ay - ir * 0.05);
                ctx.lineTo(ax - ir * 0.1, ay - ir * 0.45);
                ctx.lineTo(ax - ir * 0.15, ay + ir * 0.25);
                ctx.closePath();
                ctx.fill();
            } else {
                ctx.beginPath();
                ctx.arc(c, c, ir, 0, 2 * Math.PI);
                ctx.fill();
                ctx.globalCompositeOperation = "destination-out";
                ctx.beginPath();
                ctx.arc(c + ir * 0.45, c - ir * 0.3, ir * 0.85, 0, 2 * Math.PI);
                ctx.fill();
            }
        }
    }

    Text {
        anchors.bottom: parent.top
        anchors.bottomMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        text: btn.label
        font.family: btn.fontFamily
        font.pixelSize: btn.height * 0.32
        color: "#d9c39a"
        style: Text.Raised
        styleColor: "#000000"
        opacity: btn.hot ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
