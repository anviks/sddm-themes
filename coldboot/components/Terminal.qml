import QtQuick

// A text-mode screen: a fixed number of columns of monospace text that scroll
// up once they run off the bottom.
//
// Rows are StyledText, so one line can carry a highlight (an OK, a warning)
// without needing to be split into separate items. Anything that comes from
// outside -- hardware strings, user names -- goes through esc() first.
Item {
    id: term

    property string fontFamily: "monospace"
    property int cols: 80
    property color fg: "#cfe9f2"
    property color caretColor: fg
    property bool caretVisible: false
    property bool caretBlink: true
    property real lineSpacing: 1.0

    // Where the block caret sits. Kept by hand rather than derived, because a
    // ListModel row changing its text does not re-run a binding.
    property int caretCol: 0

    // Emitted whenever a row falls off the top, so callers holding on to a row
    // index can follow it down.
    signal scrolled()

    // The cell size follows whichever font actually loaded instead of assuming
    // 9x16: measure ten Ms at a reference size once, then scale that ratio.
    TextMetrics {
        id: ref
        font.family: term.fontFamily
        font.pixelSize: 100
        text: "MMMMMMMMMM"
    }
    readonly property real advanceRatio: ref.advanceWidth > 0 ? ref.advanceWidth / 1000 : 0.5
    readonly property real heightRatio: ref.height > 0 ? ref.height / 100 : 1.0

    readonly property real cellW: width / cols
    readonly property real pixelSize: Math.max(6, cellW / advanceRatio)
    readonly property real lineH: Math.max(1, pixelSize * heightRatio * lineSpacing)
    readonly property int rows: Math.max(1, Math.floor(height / lineH))
    readonly property int count: lines.count

    ListModel { id: lines }

    // --- text helpers -------------------------------------------------------
    function esc(s) {
        return String(s === undefined || s === null ? "" : s)
            .replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }
    // Visible length of a row, for placing the caret.
    function vis(s) {
        return String(s).replace(/<[^>]*>/g, "")
            .replace(/&nbsp;/g, " ")
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&amp;/g, "&");
    }

    // Rich text eats runs of spaces, and a text-mode screen is nothing but
    // runs of spaces. Protect the ones outside markup on the way to the screen.
    function nb(s) {
        var out = "", tag = false;
        for (var i = 0; i < s.length; i++) {
            var ch = s.charAt(i);
            if (ch === "<") tag = true;
            else if (ch === ">") tag = false;
            out += (!tag && ch === " ") ? "&nbsp;" : ch;
        }
        return out;
    }
    function pad(s, n) {
        var out = String(s);
        while (out.length < n) out += " ";
        return out;
    }

    // --- writing ------------------------------------------------------------
    function clear() {
        lines.clear();
        caretCol = 0;
    }

    function write(t, c) {
        var s = (t === undefined || t === null) ? "" : String(t);
        lines.append({ t: s, c: String(c || term.fg) });
        while (lines.count > term.rows) {
            lines.remove(0);
            scrolled();
        }
        caretCol = vis(s).length;
        return lines.count - 1;
    }

    function appendText(t) {
        if (lines.count === 0) write("");
        var i = lines.count - 1;
        var s = lines.get(i).t + String(t);
        lines.setProperty(i, "t", s);
        caretCol = vis(s).length;
    }

    function setLine(i, t, c) {
        if (i < 0 || i >= lines.count) return;
        var s = String(t);
        lines.setProperty(i, "t", s);
        if (c !== undefined) lines.setProperty(i, "c", String(c));
        if (i === lines.count - 1) caretCol = vis(s).length;
    }

    function lineText(i) { return (i >= 0 && i < lines.count) ? lines.get(i).t : ""; }
    function lastIndex() { return lines.count - 1; }
    function blank(n) { for (var i = 0; i < n; i++) write(""); }

    // --- rendering ----------------------------------------------------------
    Repeater {
        model: lines
        delegate: Text {
            y: index * term.lineH
            width: term.width
            height: term.lineH
            text: term.nb(model.t)
            color: model.c
            textFormat: Text.StyledText
            font.family: term.fontFamily
            font.pixelSize: term.pixelSize
            renderType: Text.NativeRendering
            verticalAlignment: Text.AlignVCenter
            clip: true
        }
    }

    // Block caret, parked at the end of the last line.
    Rectangle {
        id: caret
        property bool on: true
        width: term.cellW
        height: term.lineH * 0.86
        x: term.caretCol * term.cellW
        y: (lines.count - 1) * term.lineH + term.lineH * 0.07
        color: term.caretColor
        visible: term.caretVisible && lines.count > 0 && (term.caretBlink ? on : true)
        Timer {
            interval: 480
            running: term.caretVisible && term.caretBlink
            repeat: true
            onTriggered: caret.on = !caret.on
            onRunningChanged: if (!running) caret.on = true
        }
    }
}
