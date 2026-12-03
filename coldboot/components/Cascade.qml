import QtQuick

// The decryption cascade.
//
// The whole screen fills with ciphertext, and a wavefront runs down it turning
// noise into the lines passed in as `target`. Rows with nothing to say resolve
// to blank, so the hex drains off the screen and leaves the message behind.
Item {
    id: cascade

    property string fontFamily: "monospace"
    property real cellW: 10
    property real lineH: 18
    property real pixelSize: 16
    property color noiseColor: "#2b5f70"
    property color plainColor: "#d8f4ff"
    property color hotColor: "#7ff0ff"

    // target[i] is what row i says once it has resolved. Short array is fine:
    // every other row resolves to nothing.
    property var target: []
    property real progress: 0      // 0 .. 1, driven from Main

    readonly property int cols: Math.max(1, Math.floor(width / Math.max(1, cellW)))
    readonly property int rows: Math.max(1, Math.floor(height / Math.max(1, lineH)))

    readonly property string charset: "0123456789ABCDEF0123456789abcdef!*+=/\\|<>#%&@░▒▓█"

    property int frame: 0

    // Reading `frame` here is what makes the bindings below re-run every tick:
    // QML tracks whichever properties a function touches.
    function noise(n) {
        var s = "";
        if (frame < 0) return s;
        for (var i = 0; i < n; i++) {
            s += charset.charAt(Math.floor(Math.random() * charset.length));
        }
        return s;
    }

    function targetAt(i) {
        return (target && i < target.length && target[i] !== undefined) ? String(target[i]) : "";
    }

    // Rows resolve top to bottom, each over a short window, with a little
    // scatter so the edge is ragged rather than a ruler.
    function rowProgress(i) {
        var start = (i / Math.max(1, rows)) * 0.72;
        var span = 0.28;
        var p = (progress - start) / span;
        return p < 0 ? 0 : (p > 1 ? 1 : p);
    }

    Timer {
        interval: 33
        repeat: true
        running: cascade.visible && cascade.opacity > 0
        onTriggered: cascade.frame++
    }

    Repeater {
        model: cascade.rows
        delegate: Item {
            id: row
            y: index * cascade.lineH
            width: cascade.width
            height: cascade.lineH

            readonly property real rp: cascade.rowProgress(index)
            readonly property string want: cascade.targetAt(index)
            readonly property int shown: Math.floor(rp * Math.max(want.length, cascade.cols * 0.6))
            readonly property int noiseLen: Math.max(0, Math.round((1 - rp) * cascade.cols))

            Text {
                // ciphertext, eaten away from the left
                x: (cascade.cols - row.noiseLen) * cascade.cellW
                width: row.noiseLen * cascade.cellW
                height: parent.height
                text: cascade.noise(row.noiseLen)
                color: row.rp > 0 && row.rp < 1 ? cascade.hotColor : cascade.noiseColor
                textFormat: Text.PlainText
                font.family: cascade.fontFamily
                font.pixelSize: cascade.pixelSize
                renderType: Text.NativeRendering
                verticalAlignment: Text.AlignVCenter
                clip: true
            }

            Text {
                // what it turns out to say
                width: parent.width
                height: parent.height
                text: row.want.substring(0, Math.min(row.want.length, row.shown))
                color: cascade.plainColor
                textFormat: Text.PlainText
                font.family: cascade.fontFamily
                font.pixelSize: cascade.pixelSize
                renderType: Text.NativeRendering
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
