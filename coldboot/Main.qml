// Cold Boot: an SDDM login screen that pretends to be the machine starting up.
//
// A curved tube warms up, runs a POST with this machine's real hardware on it,
// and drops to a login prompt. The password echoes as a scrolling hex dump.
// Get it right and the screen decrypts itself and the tube collapses into the
// session; get it wrong and the picture tears itself apart.

import QtQuick
import QtQuick.Window
import "components"
import "post.js" as Post

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#03060a"

    // ---------- configuration (theme.conf) ----------
    function cfg(key, fallback) {
        if (typeof config === "undefined" || config === null) return fallback;
        var v = config[key];
        return (v === undefined || v === null || v === "") ? fallback : v;
    }
    function flag(key, fallback) { return String(cfg(key, fallback ? "true" : "false")) !== "false"; }
    // Colours arrive as strings and stay strings: they get pasted into markup.
    function hexOf(c) {
        var s = String(c);
        return (s.length === 9 && s.charAt(0) === "#") ? "#" + s.substring(3) : s;
    }

    readonly property string cPhosphor: hexOf(cfg("phosphorColor", "#5ad7ff"))
    readonly property string cOk: hexOf(cfg("successColor", "#9affd0"))
    readonly property string cErr: hexOf(cfg("errorColor", "#ff3344"))
    readonly property string cWarn: hexOf(cfg("warnColor", "#ffcc55"))
    readonly property string cDim: hexOf(Qt.darker(cPhosphor, 2.3))
    readonly property string cHot: hexOf(Qt.lighter(cPhosphor, 1.6))
    readonly property string cShell: hexOf(cfg("shellColor", "#23272b"))

    // What the case says. The machine itself usually knows (os-release NAME),
    // and that is likelier to be right than anything baked into the theme.
    readonly property string brand: hw.str("brand", String(cfg("brand", "VixOS")))
    readonly property string model: String(cfg("model", "CB-1987"))
    readonly property bool soundOn: flag("sound", true)
    readonly property real soundVolume: Number(cfg("soundVolume", 0.5))
    readonly property real postSpeed: Number(cfg("postSpeed", 1.0))
    readonly property int termCols: Math.max(40, Number(cfg("columns", 80)))

    // ---------- the tube ----------
    property bool shaderWanted: flag("shader", true)
    property bool shaderOk: true
    readonly property bool glassy: shaderWanted && shaderOk

    property real rasterY: 0.004      // vertical size of the raster, 1 = full
    property real beamGlow: 0         // the wash of light when the raster is lit
    property real lineOn: 0           // the collapsed horizontal line
    property real lineW: 1
    property real dotOn: 0
    property real bright: 1
    property real glitch: 0
    property real tear: 0
    property real roll: 0
    property real shake: 0

    // ---------- state ----------
    // off -> boot -> login -> checking -> denied -> granted -> collapse -> dead
    property string phase: "off"
    property int attempts: 0
    property bool cascadeOn: false
    property bool powerMenu: false
    property int pendingAction: 0     // 1 sleep, 2 restart, 3 power off

    FontLoader { id: crtFont; source: "fonts/crt.ttf" }
    readonly property string face: crtFont.status === FontLoader.Ready ? crtFont.font.family : "monospace"

    readonly property string hwPath: String(cfg("hwinfo", "/run/coldboot/hwinfo.json"))
    Hardware {
        id: hw
        jsonSource: "file://" + root.hwPath
        qmlSource: "file://" + root.hwPath.replace(/[.]json$/, ".qml")
    }

    Loader {
        id: sfx
        active: root.soundOn
        source: "SoundFx.qml"
        onLoaded: item.volume = root.soundVolume
    }
    function sound(name) { if (sfx.item) sfx.item.play(name); }

    // ---------- users and sessions ----------
    property int userIndex: (typeof userModel !== "undefined" && userModel.lastIndex >= 0) ? userModel.lastIndex : 0
    property int sessionIndex: (typeof sessionModel !== "undefined" && sessionModel.lastIndex >= 0) ? sessionModel.lastIndex : 0

    Item {
        visible: false
        Repeater {
            id: users
            model: typeof userModel !== "undefined" ? userModel : 0
            delegate: Item {
                property string uName: model.name || ""
                property string rName: model.realName || ""
            }
        }
        Repeater {
            id: sessions
            model: typeof sessionModel !== "undefined" ? sessionModel : 0
            delegate: Item { property string sName: model.name || "" }
        }
    }
    readonly property string userName: users.count > userIndex && users.itemAt(userIndex) ? users.itemAt(userIndex).uName : ""
    readonly property string realName: {
        if (users.count > userIndex && users.itemAt(userIndex)) {
            var it = users.itemAt(userIndex);
            return it.rName !== "" ? it.rName : it.uName;
        }
        return "";
    }
    readonly property string sessionName: sessions.count > sessionIndex && sessions.itemAt(sessionIndex) ? sessions.itemAt(sessionIndex).sName : ""
    readonly property string hostName: (typeof sddm !== "undefined" && sddm.hostName) ? sddm.hostName : hw.str("host", "localhost")

    // ---------- geometry ----------
    readonly property real screenH: Math.min(height * 0.74, width * 0.56)
    readonly property real screenW: screenH * 4 / 3
    readonly property real caseW: screenW * 1.09
    readonly property real caseH: screenH * 1.06 + screenH * 0.13

    // ======================================================================
    //  the room
    // ======================================================================
    Canvas {
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var w = width, h = height;
            var g = ctx.createLinearGradient(0, 0, 0, h);
            g.addColorStop(0.0, "#070a0e");
            g.addColorStop(0.62, "#0a0e12");
            g.addColorStop(0.64, "#13171c");   // where the wall meets the desk
            g.addColorStop(1.0, "#05070a");
            ctx.fillStyle = g;
            ctx.fillRect(0, 0, w, h);
        }
    }

    // light thrown back onto the wall and the desk by the tube
    Canvas {
        id: spill
        anchors.fill: parent
        opacity: Math.min(1, root.rasterY) * 0.9 * Math.min(1.6, root.bright)
        property string tint: root.cPhosphor
        onTintChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var c = Qt.darker(tint, 1.0);
            var cx = width / 2, cy = height * 0.47;
            var g = ctx.createRadialGradient(cx, cy, root.screenW * 0.3, cx, cy, root.screenW * 1.25);
            g.addColorStop(0, Qt.rgba(c.r, c.g, c.b, 0.1).toString());
            g.addColorStop(0.5, Qt.rgba(c.r, c.g, c.b, 0.035).toString());
            g.addColorStop(1, "transparent");
            ctx.fillStyle = g;
            ctx.fillRect(0, 0, width, height);

            // the pool it makes on the desk
            ctx.save();
            ctx.translate(cx, height * 0.78);
            ctx.scale(1, 0.22);
            var d = ctx.createRadialGradient(0, 0, 0, 0, 0, root.screenW * 0.72);
            d.addColorStop(0, Qt.rgba(c.r, c.g, c.b, 0.13).toString());
            d.addColorStop(1, "transparent");
            ctx.fillStyle = d;
            ctx.beginPath();
            ctx.arc(0, 0, root.screenW * 0.72, 0, 2 * Math.PI);
            ctx.fill();
            ctx.restore();
        }
    }

    // ======================================================================
    //  the monitor
    // ======================================================================
    Item {
        id: monitor
        width: root.caseW
        height: root.caseH
        x: (root.width - width) / 2
        y: (root.height - height) / 2 - root.height * 0.015

        readonly property real sx: (width - root.screenW) / 2
        readonly property real sy: root.screenH * 0.045

        Bezel {
            anchors.fill: parent
            shell: root.cShell
            screenX: monitor.sx
            screenY: monitor.sy
            screenW: root.screenW
            screenH: root.screenH
        }

        Item {
            id: screenArea
            x: monitor.sx
            y: monitor.sy
            width: root.screenW
            height: root.screenH
            clip: true

            // ---------- what the tube is showing ----------
            Item {
                id: content
                anchors.fill: parent

                Item {
                    id: raster
                    anchors.fill: parent
                    transform: [
                        Scale {
                            origin.x: raster.width / 2
                            origin.y: raster.height / 2
                            yScale: root.rasterY
                        },
                        Translate { x: root.shake }
                    ]

                    // the lit phosphor bed behind the text
                    Rectangle {
                        anchors.fill: parent
                        color: root.cPhosphor
                        opacity: 0.045 + root.beamGlow * 0.5
                    }

                    Terminal {
                        id: term
                        // The cascade takes the whole screen over when it runs.
                        visible: !root.cascadeOn
                        x: parent.width * 0.038
                        y: parent.height * 0.038
                        width: parent.width * 0.924
                        height: parent.height * 0.855
                        cols: root.termCols
                        fontFamily: root.face
                        fg: root.cPhosphor
                        caretColor: root.cHot
                        onScrolled: root.rowsScrolled()
                    }

                    // the line SDDM normally puts in a combo box
                    Text {
                        id: statusBar
                        visible: !root.cascadeOn
                        x: term.x
                        width: term.width
                        y: term.y + term.height + term.lineH * 0.35
                        font.family: root.face
                        font.pixelSize: term.pixelSize * 0.92
                        color: root.cDim
                        textFormat: Text.StyledText
                        renderType: Text.NativeRendering
                        text: {
                            var left = "F1 user   F2 session   F12 power";
                            var mid = term.esc(root.sessionName || "default session");
                            var caps = (typeof keyboard !== "undefined" && keyboard && keyboard.capsLock)
                                ? "  <font color=\"" + root.cWarn + "\">CAPS</font>" : "";
                            return term.nb(left + "    &lt;" + mid + "&gt;" + caps);
                        }
                    }

                    // ACCESS DENIED, and anything else that has to be shouted
                    Text {
                        id: shout
                        anchors.centerIn: parent
                        font.family: root.face
                        font.pixelSize: term.lineH * 2.2
                        color: root.cErr
                        text: ""
                        opacity: 0
                        renderType: Text.NativeRendering
                    }

                    Cascade {
                        id: cascade
                        x: term.x
                        y: term.y
                        width: term.width
                        height: term.height
                        visible: opacity > 0
                        opacity: 0
                        fontFamily: root.face
                        cellW: term.cellW
                        lineH: term.lineH
                        pixelSize: term.pixelSize
                        noiseColor: root.cDim
                        hotColor: root.cPhosphor
                        plainColor: root.cHot
                    }
                }

                // ---------- the collapse ----------
                Rectangle {
                    id: collapseLine
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: (parent.height - height) / 2
                    width: parent.width * root.lineW
                    height: Math.max(2, parent.height * 0.0035)
                    color: "#ffffff"
                    opacity: root.lineOn
                    visible: opacity > 0
                }

                Rectangle {
                    id: collapseDot
                    anchors.centerIn: parent
                    width: Math.max(3, parent.height * 0.006)
                    height: width
                    radius: width / 2
                    color: "#ffffff"
                    opacity: root.dotOn
                    visible: opacity > 0
                }
            }

            // ---------- the glass ----------
            Loader {
                id: glassLoader
                anchors.fill: parent
                active: root.glassy
                sourceComponent: glassComponent
            }

            Component {
                id: glassComponent
                CrtGlass {
                    source: content
                    curvature: Number(root.cfg("curvature", 1.0))
                    scanlines: Math.max(120, Math.round(root.screenH * Number(root.cfg("scanlineDensity", 0.62))))
                    scanDepth: Number(root.cfg("scanDepth", 0.3))
                    maskDepth: Number(root.cfg("maskDepth", 0.2))
                    glow: Number(root.cfg("glow", 0.55))
                    aberration: Number(root.cfg("aberration", 0.0016))
                    vignette: Number(root.cfg("vignette", 0.45))
                    flicker: Number(root.cfg("flicker", 0.03))
                    brightness: root.bright
                    glitch: root.glitch
                    tear: root.tear
                    roll: root.roll
                    onFailed: root.shaderOk = false
                }
            }

            Loader {
                anchors.fill: parent
                active: !root.glassy
                sourceComponent: FlatGlass {
                    source: content
                    glow: Number(root.cfg("glow", 0.55)) * 0.8
                    scanDepth: Number(root.cfg("scanDepth", 0.3))
                }
            }

            // The shader draws into a rectangle; the tube is not one. This
            // covers the four corners back up -- in the colour of the recess
            // around them, not a flat black, or the patches read as a ring --
            // and puts the inner shadow back on top of the glass.
            Canvas {
                anchors.fill: parent
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    var r = Math.min(width, height) * 0.07;
                    // the recess gradient, continued into this rectangle: it
                    // runs from m above the hole to m below it (see Bezel.qml,
                    // which sizes the lip the same way)
                    var m = Math.max(2, Math.min(monitor.sx, monitor.sy) * 0.45);
                    var g = ctx.createLinearGradient(0, -m, 0, height + m);
                    g.addColorStop(0, Qt.darker(root.cShell, 1.5).toString());
                    g.addColorStop(0.5, Qt.darker(root.cShell, 1.25).toString());
                    g.addColorStop(1, Qt.darker(root.cShell, 1.75).toString());
                    ctx.fillStyle = g;
                    ctx.fillRect(0, 0, width, height);

                    function face() {
                        ctx.beginPath();
                        ctx.moveTo(r, 0);
                        ctx.lineTo(width - r, 0);
                        ctx.quadraticCurveTo(width, 0, width, r);
                        ctx.lineTo(width, height - r);
                        ctx.quadraticCurveTo(width, height, width - r, height);
                        ctx.lineTo(r, height);
                        ctx.quadraticCurveTo(0, height, 0, height - r);
                        ctx.lineTo(0, r);
                        ctx.quadraticCurveTo(0, 0, r, 0);
                        ctx.closePath();
                    }

                    ctx.globalCompositeOperation = "destination-out";
                    face();
                    ctx.fill();

                    ctx.globalCompositeOperation = "source-over";
                    ctx.save();
                    face();
                    ctx.clip();
                    ctx.strokeStyle = "rgba(0,0,0,0.75)";
                    ctx.lineWidth = Math.max(2, width * 0.006);
                    face();
                    ctx.stroke();
                    ctx.restore();
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: pw.forceActiveFocus()
            }
        }

        // ---------- the chin ----------
        Text {
            id: brandPlate
            x: monitor.sx
            y: monitor.sy + root.screenH + root.screenH * 0.045
            text: root.brand.toUpperCase()
            font.family: root.face
            font.pixelSize: root.screenH * 0.036
            font.letterSpacing: root.screenH * 0.008
            color: "#8c99a3"
            style: Text.Raised
            styleColor: "#05070a"
            opacity: 0.85
        }

        Text {
            x: brandPlate.x + brandPlate.width + root.screenH * 0.02
            y: brandPlate.y + brandPlate.height * 0.3
            text: root.model
            font.family: root.face
            font.pixelSize: root.screenH * 0.022
            color: "#58646d"
        }

        Row {
            spacing: root.screenH * 0.03
            x: monitor.sx + root.screenW * 0.44
            y: brandPlate.y + brandPlate.height * 0.1

            Led {
                id: powerLed
                width: root.screenH * 0.018
                height: width
                glowColor: root.phase === "denied" ? root.cErr
                           : (root.phase === "granted" ? root.cOk : root.cPhosphor)
                level: root.phase === "off" || root.phase === "dead" ? 0.12 : 1
                pulse: root.phase === "checking"
            }
            Led {
                width: root.screenH * 0.018
                height: width
                glowColor: root.cWarn
                level: term.count > 0 && root.phase === "boot" ? 1 : 0.1
                pulse: root.phase === "boot"
            }
        }

        Row {
            spacing: root.screenH * 0.028
            x: monitor.sx + root.screenW - width
            y: brandPlate.y - root.screenH * 0.004

            BezelButton {
                width: root.screenH * 0.072
                height: root.screenH * 0.036
                kind: "sleep"
                label: "sleep"
                fontFamily: root.face
                face: Qt.lighter(root.cShell, 1.1)
                visible: typeof sddm !== "undefined" && sddm.canSuspend
                onClicked: root.powerDown(1)
            }
            BezelButton {
                width: root.screenH * 0.072
                height: root.screenH * 0.036
                kind: "restart"
                label: "restart"
                fontFamily: root.face
                face: Qt.lighter(root.cShell, 1.1)
                visible: typeof sddm !== "undefined" && sddm.canReboot
                onClicked: root.powerDown(2)
            }
            BezelButton {
                width: root.screenH * 0.072
                height: root.screenH * 0.036
                kind: "power"
                label: "shut down"
                fontFamily: root.face
                face: Qt.lighter(root.cShell, 1.1)
                visible: typeof sddm !== "undefined" && sddm.canPowerOff
                onClicked: root.powerDown(3)
            }
        }
    }

    // ======================================================================
    //  the POST
    // ======================================================================
    property var steps: []
    property int stepIndex: 0
    property int memRow: -1
    property int memValue: 0
    property int memTarget: 0
    property string typeBuf: ""

    Timer { id: stepTimer; onTriggered: root.runStep() }

    function pal() {
        return { fg: cPhosphor, dim: cDim, hot: cHot, ok: cOk, warn: cWarn, err: cErr };
    }

    function env() {
        var now = new Date();
        return {
            brand: brand,
            host: hostName,
            year: Qt.formatDate(now, "yyyy"),
            time: Qt.formatTime(now, "HH:mm:ss"),
            date: Qt.formatDate(now, "ddd d MMM yyyy"),
            // The greeter knows this much by itself, service or no service.
            video: Math.round(Screen.width) + "x" + Math.round(Screen.height) +
                   (Screen.model ? "  (" + Screen.model + ")" : "")
        };
    }

    function startPost() {
        // The tube can be switched off again before it has finished warming up.
        if (phase !== "off") return;
        phase = "boot";
        steps = Post.script(hw, env(), pal());
        stepIndex = 0;
        if (postSpeed <= 0) { skipPost(); return; }
        runStep();
    }

    function advance(d) {
        stepIndex++;
        stepTimer.interval = Math.max(1, Math.round((d === undefined ? 40 : d) / Math.max(0.05, postSpeed)));
        stepTimer.restart();
    }

    function runStep() {
        if (phase !== "boot") return;
        if (stepIndex >= steps.length) { startLogin(); return; }
        var s = steps[stepIndex];
        switch (s.k) {
        case "line":
            term.write(s.t, s.c);
            advance(s.d);
            break;
        case "append":
            term.appendText(s.c ? "<font color=\"" + s.c + "\">" + s.t + "</font>" : s.t);
            advance(s.d);
            break;
        case "type":
            typeBuf = s.t;
            term.write("", s.c);
            typeTimer.interval = Math.max(1, Math.round(s.d / Math.max(0.05, postSpeed)));
            typeTimer.restart();
            break;
        case "mem":
            memRow = term.lastIndex();
            memTarget = s.n;
            memValue = 0;
            memTimer.interval = 28;
            memTimer.restart();
            break;
        case "clear":
            term.clear();
            forgetRows();
            advance(90);
            break;
        case "sound":
            sound(s.t);
            advance(s.d === undefined ? 10 : s.d);
            break;
        default:
            advance(s.d);
        }
    }

    Timer {
        id: typeTimer
        repeat: true
        onTriggered: {
            if (root.typeBuf.length === 0) { stop(); root.advance(60); return; }
            term.appendText(root.typeBuf.charAt(0));
            root.typeBuf = root.typeBuf.substring(1);
        }
    }

    Timer {
        id: memTimer
        repeat: true
        onTriggered: {
            var stepKb = Math.max(1024, Math.round(root.memTarget / 48 / 1024) * 1024);
            root.memValue = Math.min(root.memTarget, root.memValue + stepKb);
            var txt = ("00000000" + root.memValue).slice(-8) + "K";
            term.setLine(root.memRow, term.lineText(root.memRow).replace(/[0-9]{8}K$/, "") + txt);
            if (root.memValue >= root.memTarget) { stop(); root.advance(120); }
        }
    }

    // Any key during the POST dumps the rest of it on the screen at once.
    function skipPost() {
        stepTimer.stop();
        typeTimer.stop();
        memTimer.stop();
        var guard = 0;
        while (stepIndex < steps.length && guard++ < 400) {
            var s = steps[stepIndex];
            if (s.k === "line") term.write(s.t, s.c);
            else if (s.k === "append") term.appendText(s.c ? "<font color=\"" + s.c + "\">" + s.t + "</font>" : s.t);
            else if (s.k === "type") term.write(s.t, s.c);
            else if (s.k === "clear") { term.clear(); forgetRows(); }
            else if (s.k === "mem") {
                term.setLine(term.lastIndex(),
                             term.lineText(term.lastIndex()) + ("00000000" + s.n).slice(-8) + "K");
            }
            stepIndex++;
        }
        startLogin();
    }

    // ======================================================================
    //  the prompt
    // ======================================================================
    property int loginRow: -1
    property int pwRow: -1
    property int churnRow: -1
    property var hexGroups: []
    property int lastLen: 0
    property bool quiet: false

    readonly property string pwLabel: "Password: "

    function forgetRows() { loginRow = -1; pwRow = -1; churnRow = -1; memRow = -1; }

    function rowsScrolled() {
        if (loginRow >= 0) loginRow--;
        if (pwRow >= 0) pwRow--;
        if (churnRow >= 0) churnRow--;
        if (memRow >= 0) memRow--;
    }

    function prompt() {
        loginRow = term.write(term.esc(hostName) + " login: " +
                              "<font color=\"" + cHot + "\">" + term.esc(userName || "none") + "</font>");
        pwRow = term.write(pwLabel);
        term.caretVisible = true;
    }

    function startLogin() {
        stepTimer.stop();
        phase = "login";
        term.write("");
        prompt();
        pw.forceActiveFocus();
    }

    // --- the hex echo -------------------------------------------------------
    // Two to three bytes per keystroke, from a stream that has nothing to do
    // with what was typed. It is an echo, not a cipher: it must not carry the
    // password in it.
    function randomBytes(n) {
        var s = "";
        for (var i = 0; i < n; i++) {
            var b = Math.floor(Math.random() * 256);
            s += (b < 16 ? "0" : "") + b.toString(16) + " ";
        }
        return s;
    }

    function drawPassword() {
        if (pwRow < 0) return;
        var stream = hexGroups.join("");
        var room = Math.max(8, term.cols - pwLabel.length - 1);
        var shown = stream.length > room ? stream.substring(stream.length - room) : stream;
        term.setLine(pwRow, pwLabel + "<font color=\"" + cHot + "\">" + shown + "</font>");
    }

    function onPwLen(n) {
        if (quiet) { lastLen = n; return; }
        var d = n - lastLen;
        if (d > 0) {
            for (var i = 0; i < d; i++) hexGroups.push(randomBytes(1 + Math.floor(Math.random() * 2)));
            sound("clack");
        } else if (d < 0) {
            for (var j = 0; j < -d && hexGroups.length > 0; j++) hexGroups.pop();
            sound("clack");
        }
        lastLen = n;
        drawPassword();
    }

    function clearPassword() {
        quiet = true;
        pw.text = "";
        quiet = false;
        lastLen = 0;
        hexGroups = [];
        drawPassword();
    }

    function cycleUser(d) {
        if (phase !== "login" || users.count < 2) return;
        userIndex = (userIndex + d + users.count) % users.count;
        clearPassword();
        if (loginRow >= 0) {
            term.setLine(loginRow, term.esc(hostName) + " login: " +
                         "<font color=\"" + cHot + "\">" + term.esc(userName) + "</font>");
            drawPassword();
        }
        sound("clack");
    }

    function cycleSession(d) {
        if (sessions.count < 2) return;
        sessionIndex = (sessionIndex + d + sessions.count) % sessions.count;
        sound("clack");
    }

    // ======================================================================
    //  trying the password
    // ======================================================================
    function submit() {
        if (phase !== "login") return;
        phase = "checking";
        term.caretVisible = false;
        term.write("");
        churnRow = term.write("verifying key material  ", cDim);
        churnTimer.start();
        tryTimer.start();
    }

    Timer {
        id: churnTimer
        interval: 60
        repeat: true
        onTriggered: {
            if (root.churnRow < 0) return;
            term.setLine(root.churnRow, "verifying key material  <font color=\"" + root.cPhosphor + "\">" +
                         root.randomBytes(8).toUpperCase() + "</font>");
        }
    }

    Timer {
        id: tryTimer
        interval: 620
        onTriggered: {
            if (typeof sddm !== "undefined") sddm.login(root.userName, pw.text, root.sessionIndex);
            stallTimer.start();
        }
    }

    // --test-mode never answers; let the user try again rather than hang.
    Timer {
        id: stallTimer
        interval: 9000
        onTriggered: if (root.phase === "checking") root.deny()
    }

    Connections {
        target: typeof sddm !== "undefined" ? sddm : null
        function onLoginFailed() { stallTimer.stop(); root.deny(); }
        function onLoginSucceeded() { stallTimer.stop(); root.grant(); }
    }

    // ---------- denied ----------
    function deny() {
        churnTimer.stop();
        stallTimer.stop();
        phase = "denied";
        attempts++;
        sound("buzz");
        if (churnRow >= 0) term.setLine(churnRow, "verifying key material  FAILED", cErr);
        shout.text = "ACCESS DENIED";
        denyAnim.restart();
    }

    SequentialAnimation {
        id: denyAnim
        ParallelAnimation {
            NumberAnimation { target: root; property: "tear"; from: 0.95; to: 0.1; duration: 820; easing.type: Easing.OutQuad }
            SequentialAnimation {
                NumberAnimation { target: root; property: "roll"; from: 0; to: 0.6; duration: 120 }
                NumberAnimation { target: root; property: "roll"; from: 0.6; to: 0; duration: 420; easing.type: Easing.OutQuad }
            }
            SequentialAnimation {
                loops: 4
                NumberAnimation { target: shout; property: "opacity"; to: 1; duration: 70 }
                PauseAnimation { duration: 90 }
                NumberAnimation { target: shout; property: "opacity"; to: 0; duration: 70 }
                PauseAnimation { duration: 60 }
            }
            SequentialAnimation {
                loops: 6
                NumberAnimation { target: root; property: "shake"; to: root.screenW * 0.012; duration: 45 }
                NumberAnimation { target: root; property: "shake"; to: -root.screenW * 0.01; duration: 45 }
            }
            SequentialAnimation {
                NumberAnimation { target: root; property: "bright"; to: 1.5; duration: 90 }
                NumberAnimation { target: root; property: "bright"; to: 1.0; duration: 500 }
            }
        }
        ScriptAction { script: { root.tear = 0; root.shake = 0; root.roll = 0; shout.opacity = 0; } }
        PauseAnimation { duration: 260 }
        ScriptAction { script: root.backToPrompt() }
    }

    function backToPrompt() {
        clearPassword();
        term.write("authentication failure (attempt " + attempts + ")", cErr);
        term.write("");
        phase = "login";
        prompt();
        pw.forceActiveFocus();
    }

    // ---------- granted ----------
    function grant() {
        churnTimer.stop();
        phase = "granted";
        sound("decrypt");
        if (churnRow >= 0) term.setLine(churnRow, "verifying key material  ACCEPTED", cOk);
        cascade.target = cascadeLines();
        cascadeOn = true;
        grantAnim.restart();
    }

    function cascadeLines() {
        var pad = "        ";
        var rows = Math.max(1, cascade.rows);
        var out = [];
        var body = [
            "ACCESS GRANTED",
            "",
            "KEY MATERIAL ............ VERIFIED",
            "SESSION ................. " + (sessionName || "default"),
            "USER .................... " + (userName || "-"),
            "HOST .................... " + hostName,
            "",
            "WELCOME BACK, " + (realName || userName || "").toUpperCase()
        ];
        var top = Math.max(0, Math.floor((rows - body.length) / 2));
        for (var i = 0; i < rows; i++) {
            var b = i - top;
            out.push(b >= 0 && b < body.length && body[b] !== "" ? pad + body[b] : "");
        }
        return out;
    }

    SequentialAnimation {
        id: grantAnim
        PauseAnimation { duration: 140 }
        ScriptAction { script: { cascade.progress = 0; cascade.opacity = 1; term.caretVisible = false; } }
        ParallelAnimation {
            NumberAnimation { target: cascade; property: "progress"; from: 0; to: 1; duration: 1500; easing.type: Easing.InOutQuad }
            SequentialAnimation {
                NumberAnimation { target: root; property: "glitch"; from: 0; to: 1; duration: 160 }
                NumberAnimation { target: root; property: "glitch"; to: 0.25; duration: 700; easing.type: Easing.OutQuad }
                NumberAnimation { target: root; property: "glitch"; to: 0; duration: 640 }
            }
            SequentialAnimation {
                NumberAnimation { target: root; property: "bright"; to: 1.35; duration: 300 }
                NumberAnimation { target: root; property: "bright"; to: 1.0; duration: 900 }
            }
        }
        PauseAnimation { duration: 520 }
        ScriptAction { script: root.collapse() }
    }

    // ======================================================================
    //  the tube going out: this is the transition into the session
    // ======================================================================
    function collapse() {
        phase = "collapse";
        sound("snap");
        collapseAnim.restart();
    }

    SequentialAnimation {
        id: collapseAnim

        // the picture blooms as the drive voltage drops
        ParallelAnimation {
            NumberAnimation { target: root; property: "bright"; to: 1.6; duration: 110 }
            NumberAnimation { target: root; property: "beamGlow"; to: 0.08; duration: 110 }
        }
        // the raster folds into a line
        ParallelAnimation {
            NumberAnimation { target: root; property: "rasterY"; to: 0.004; duration: 230; easing.type: Easing.InQuad }
            NumberAnimation { target: root; property: "lineOn"; to: 1; duration: 180 }
            NumberAnimation { target: root; property: "bright"; to: 2.1; duration: 230 }
        }
        PauseAnimation { duration: 90 }
        // the line pulls in to a dot
        ParallelAnimation {
            NumberAnimation { target: root; property: "lineW"; to: 0.0; duration: 200; easing.type: Easing.InQuad }
            NumberAnimation { target: root; property: "dotOn"; to: 1; duration: 120 }
            NumberAnimation { target: root; property: "beamGlow"; to: 0; duration: 200 }
        }
        ScriptAction { script: root.lineOn = 0 }
        // and the dot burns out
        ParallelAnimation {
            NumberAnimation { target: root; property: "dotOn"; to: 0; duration: 620; easing.type: Easing.InQuad }
            NumberAnimation { target: root; property: "bright"; to: 0; duration: 620 }
        }
        ScriptAction { script: root.afterCollapse() }
    }

    function afterCollapse() {
        phase = "dead";
        if (typeof sddm === "undefined") return;
        if (pendingAction === 1) sddm.suspend();
        else if (pendingAction === 2) sddm.reboot();
        else if (pendingAction === 3) sddm.powerOff();
    }

    // The power buttons get the same ending: the tube goes out first.
    function powerDown(action) {
        if (phase === "collapse" || phase === "dead" || phase === "granted") return;
        pendingAction = action;
        powerMenu = false;
        stepTimer.stop();
        churnTimer.stop();
        collapse();
    }

    // ======================================================================
    //  power-on
    // ======================================================================
    SequentialAnimation {
        id: powerOn
        ScriptAction { script: root.sound("degauss") }
        ParallelAnimation {
            NumberAnimation { target: root; property: "lineOn"; from: 0; to: 1; duration: 130 }
            NumberAnimation { target: root; property: "bright"; from: 0.2; to: 2.4; duration: 130 }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "rasterY"; from: 0.004; to: 1; duration: 420; easing.type: Easing.OutQuart }
            NumberAnimation { target: root; property: "lineOn"; to: 0; duration: 260 }
            NumberAnimation { target: root; property: "beamGlow"; from: 0.5; to: 0; duration: 700 }
            NumberAnimation { target: root; property: "bright"; to: 1.0; duration: 600 }
        }
        // the picture settles: the vertical hold takes a moment to lock
        SequentialAnimation {
            NumberAnimation { target: root; property: "roll"; from: 0.25; to: 0; duration: 520; easing.type: Easing.OutQuad }
        }
        ScriptAction { script: root.startPost() }
    }

    // ======================================================================
    //  input
    // ======================================================================
    TextInput {
        id: pw
        objectName: "pw"
        width: 1
        height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        readOnly: root.phase !== "login"
        onTextChanged: root.onPwLen(text.length)
        Keys.onPressed: function (event) { root.handleKey(event); }
    }

    function openPowerMenu() {
        if (typeof sddm === "undefined") return;
        powerMenu = true;
        term.caretVisible = false;
        term.write("power: [s]leep  [r]estart  [p]ower off  [esc] cancel", cWarn);
    }

    function closePowerMenu(msg) {
        powerMenu = false;
        term.write(msg === undefined ? "cancelled" : msg, cDim);
        term.write("");
        prompt();
        drawPassword();
    }

    function handleKey(event) {
        // The tube is still warming up: nothing to skip yet.
        if (phase === "off") { event.accepted = true; return; }
        // Any key during the POST dumps the rest of it and drops to the prompt.
        if (phase === "boot") {
            skipPost();
            event.accepted = true;
            return;
        }
        if (powerMenu) {
            event.accepted = true;
            if (event.key === Qt.Key_S && sddm.canSuspend) powerDown(1);
            else if (event.key === Qt.Key_R && sddm.canReboot) powerDown(2);
            else if (event.key === Qt.Key_P && sddm.canPowerOff) powerDown(3);
            else if (event.key === Qt.Key_Escape) closePowerMenu();
            return;
        }
        if (phase !== "login") { event.accepted = true; return; }

        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            submit();
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape) {
            clearPassword();
            sound("clack");
            event.accepted = true;
        } else if (event.key === Qt.Key_F1 || event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
            var dir = event.key === Qt.Key_Up ? -1 : 1;
            if (event.key === Qt.Key_F1 && (event.modifiers & Qt.ShiftModifier)) dir = -1;
            cycleUser(dir);
            event.accepted = true;
        } else if (event.key === Qt.Key_F2) {
            cycleSession((event.modifiers & Qt.ShiftModifier) ? -1 : 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_F12) {
            openPowerMenu();
            event.accepted = true;
        }
    }

    Component.onCompleted: {
        pw.forceActiveFocus();
        powerOn.start();
    }
}
