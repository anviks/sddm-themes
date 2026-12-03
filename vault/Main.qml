// Vault: an SDDM login screen built as a working bank-vault door.
// Each keystroke turns a tumbler ring; the bolts withdraw and the door swings
// open when the password is accepted, and the mechanism jams when it isn't.

import QtQuick
import "components"

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#07080a"

    // ---------- configuration (theme.conf) ----------
    function cfg(key, fallback) {
        if (typeof config === "undefined" || config === null) return fallback;
        var v = config[key];
        return (v === undefined || v === null || v === "") ? fallback : v;
    }
    readonly property bool soundOn: String(cfg("sound", "true")) !== "false"
    readonly property real soundVolume: Number(cfg("soundVolume", 0.6))
    readonly property bool dustOn: String(cfg("dust", "true")) !== "false"
    readonly property real doorScale: Number(cfg("doorScale", 1.0))
    readonly property int openDuration: Number(cfg("openDuration", 2400))
    readonly property color brass: cfg("brassColor", "#b8945a")
    readonly property color lampIdle: cfg("lampColor", "#ffb347")
    readonly property color lampGood: cfg("successColor", "#7fd1ae")
    readonly property color lampBad: cfg("errorColor", "#e0533a")

    // Cinzel is cast lettering: the name on the door and the name of whoever is
    // standing at it. Everything that is an instrument reading gets the mono.
    FontLoader { id: cinzel; source: "fonts/Cinzel.ttf" }
    readonly property string face: cinzel.status === FontLoader.Ready ? cinzel.font.family : "serif"
    readonly property string mono: {
        var want = ["JetBrains Mono", "JetBrainsMono Nerd Font", "DejaVu Sans Mono", "monospace"];
        var have = Qt.fontFamilies();
        for (var i = 0; i < want.length; i++)
            if (have.indexOf(want[i]) >= 0) return want[i];
        return "monospace";
    }

    // ---------- the scene is lit by one lamp, high and to the left ----------
    readonly property real lampX: width * 0.2
    readonly property real lampY: -height * 0.06
    readonly property real floorY: height * 0.9

    // ---------- geometry ----------
    // The door is not in the middle. It sits to the right of centre with the
    // readout opposite it, which is what keeps the screen from reading as a
    // poster of a vault door.
    readonly property real doorR: Math.min(height * 0.345, width * 0.242) * doorScale
    readonly property real cx: width * 0.635
    readonly property real cy: height * 0.47
    readonly property real colX: width * 0.082
    readonly property real lightAngle: Math.atan2(lampY - cy, lampX - cx)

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
    readonly property string displayName: {
        if (users.count > userIndex && users.itemAt(userIndex)) {
            var it = users.itemAt(userIndex);
            return it.rName !== "" ? it.rName : it.uName;
        }
        return "";
    }
    readonly property string sessionName: sessions.count > sessionIndex && sessions.itemAt(sessionIndex) ? sessions.itemAt(sessionIndex).sName : ""
    readonly property string hostName: typeof sddm !== "undefined" ? sddm.hostName : ""

    function cycleUser(d) {
        if (phase !== "idle" || users.count < 2) return;
        userIndex = (userIndex + d + users.count) % users.count;
        clearPassword();
    }
    function cycleSession(d) {
        if (sessions.count < 2) return;
        sessionIndex = (sessionIndex + d + sessions.count) % sessions.count;
    }

    // ---------- mechanism state ----------
    property string phase: "idle"          // idle | checking | denied | open
    property real outerStep: 0
    property real midStep: 0
    property real innerStep: 0
    property real mech: 0                   // gear train position, in teeth
    property real mechShown: mech
    Behavior on mechShown { SpringAnimation { spring: 3.5; damping: 0.3; epsilon: 0.01 } }
    property real openT: 0                  // 0..1 timeline of the opening sequence
    property real jamT: 0                   // 0..1 timeline of the jam
    property int lastLen: 0
    property bool silent: false

    readonly property int outerNotches: 50
    readonly property int midNotches: 40
    readonly property int innerNotches: 24
    readonly property int boltCount: 8

    function clamp01(x) { return Math.max(0, Math.min(1, x)); }
    function seg(t, a, b) { return clamp01((t - a) / (b - a)); }
    function ease(x) { return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2; }

    function sound(name) { if (sfx.item) sfx.item.play(name); }

    function turn(i, s) {
        var k = i % 3;
        if (k === 0) outerStep += s;
        else if (k === 1) midStep += s;
        else innerStep += s;
        mech += s;
    }

    function typed(n) {
        var d = n - lastLen;
        if (!silent && d !== 0) {
            if (d > 0) for (var i = lastLen; i < n; i++) turn(i, 1);
            else for (var j = lastLen - 1; j >= n; j--) turn(j, -1);
            sound(d > 0 ? "tick" : "untick");
        }
        lastLen = n;
    }

    function clearPassword() {
        silent = true;
        pw.text = "";
        silent = false;
        outerStep = 0; midStep = 0; innerStep = 0; mech = 0;
    }

    function submit() {
        if (phase !== "idle") return;
        phase = "checking";
        // the tumblers line up under the index before the lock is tried
        outerStep = Math.round(outerStep / outerNotches) * outerNotches;
        midStep = Math.round(midStep / midNotches) * midNotches;
        innerStep = Math.round(innerStep / innerNotches) * innerNotches;
        mech += 3;
        tryTimer.start();
    }

    Timer {
        id: tryTimer
        interval: 550
        onTriggered: {
            sddm.login(root.userName, pw.text, root.sessionIndex);
            stallTimer.start();
        }
    }
    Timer {   // if nothing answers (for example in --test-mode), let the user try again
        id: stallTimer
        interval: 9000
        onTriggered: if (root.phase === "checking") root.phase = "idle"
    }

    Connections {
        target: typeof sddm !== "undefined" ? sddm : null
        function onLoginFailed() { stallTimer.stop(); jamAnim.restart(); }
        function onLoginSucceeded() { stallTimer.stop(); openAnim.restart(); }
    }

    SequentialAnimation {
        id: jamAnim
        ScriptAction { script: { root.phase = "denied"; root.sound("jam"); } }
        NumberAnimation { target: root; property: "jamT"; from: 0; to: 1; duration: 900 }
        ScriptAction { script: { root.jamT = 0; root.clearPassword(); } }
        PauseAnimation { duration: 1100 }
        ScriptAction { script: root.phase = "idle" }
    }

    SequentialAnimation {
        id: openAnim
        ScriptAction { script: { root.phase = "open"; root.soundMark = 0; } }
        NumberAnimation { target: root; property: "openT"; from: 0; to: 1; duration: root.openDuration }
    }

    // sounds keyed to the opening timeline
    property int soundMark: 0
    readonly property var soundCues: [[0.03, "clunk"], [0.17, "clunk"], [0.31, "clunk"], [0.5, "open"]]
    onOpenTChanged: {
        while (soundMark < soundCues.length && openT >= soundCues[soundMark][0]) {
            sound(soundCues[soundMark][1]);
            soundMark++;
        }
    }

    // derived motion
    readonly property real jamEnv: jamT > 0 ? (1 - jamT) : 0
    readonly property real shakeX: jamT > 0 ? Math.sin(jamT * Math.PI * 16) * jamEnv * doorR * 0.03 : 0
    readonly property real hubSpin: ease(seg(openT, 0.08, 0.5)) * 540 + (phase === "checking" ? 8 : 0)
    readonly property real gearSpin: ease(seg(openT, 0.04, 0.62)) * 48
    readonly property real doorAngle: ease(seg(openT, 0.5, 0.96)) * 104
    readonly property real lightUp: seg(openT, 0.42, 0.8)
    readonly property real flood: seg(openT, 0.84, 1.0)
    function boltOut(i) { return 1 - ease(seg(openT, 0.02 + i * 0.03, 0.14 + i * 0.03)); }

    readonly property color lampNow: phase === "denied" ? lampBad : (phase === "open" ? lampGood : lampIdle)

    // ---------- scene ----------

    Room {
        anchors.fill: parent
        lightX: root.lampX
        lightY: root.lampY
        floorY: root.floorY
        grime: Qt.resolvedUrl("assets/grime.png")
    }

    // the lamp itself, raking down across the wall
    Item {
        anchors.fill: parent
        Rectangle {
            width: root.width * 0.34
            height: root.height * 2.4
            x: root.lampX - width * 0.3
            y: -root.height * 0.75
            rotation: -26
            transformOrigin: Item.Top
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.42; color: Qt.rgba(1, 0.92, 0.76, 0.045) }
                GradientStop { position: 0.58; color: Qt.rgba(1, 0.92, 0.76, 0.055) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.dustOn
        source: "components/Dust.qml"
        onLoaded: item.sprite = Qt.resolvedUrl("assets/dust.png")
    }

    // conduit from the frame out to the gearbox
    Canvas {
        id: conduit
        anchors.fill: parent
        antialiasing: true
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var bx = gearbox.x + gearbox.width / 2, by = gearbox.y + gearbox.height / 2;
            var dir = Math.atan2(by - root.cy, bx - root.cx);
            var x0 = root.cx + Math.cos(dir) * root.doorR * 1.18;
            var y0 = root.cy + Math.sin(dir) * root.doorR * 1.18;
            var x1 = bx, y1 = by;
            var ang = Math.atan2(y1 - y0, x1 - x0), len = Math.hypot(x1 - x0, y1 - y0);
            var tw = root.doorR * 0.085;
            ctx.save();
            ctx.translate(x0, y0);
            ctx.rotate(ang);
            var g = ctx.createLinearGradient(0, -tw / 2, 0, tw / 2);
            g.addColorStop(0.00, "#0c0e10");
            g.addColorStop(0.26, "#596069");
            g.addColorStop(0.5, "#333940");
            g.addColorStop(1.00, "#0a0b0d");
            ctx.fillStyle = g;
            ctx.fillRect(0, -tw / 2, len, tw);
            // the collars that join the lengths of pipe
            for (var i = 1; i < 4; i++) {
                var cxp = len * i / 4;
                ctx.fillStyle = "rgba(0,0,0,0.45)";
                ctx.fillRect(cxp - tw * 0.1, -tw * 0.62, tw * 0.2, tw * 1.24);
                ctx.fillStyle = "rgba(220,214,200,0.1)";
                ctx.fillRect(cxp - tw * 0.1, -tw * 0.62, tw * 0.06, tw * 1.24);
            }
            ctx.restore();
        }
    }

    Mechanism {
        id: gearbox
        size: root.doorR * 0.52
        drive: root.mechShown + root.gearSpin
        brass: root.brass
        lightAngle: root.lightAngle
        x: Math.min(root.width - width - root.width * 0.04, root.cx + root.doorR * 1.52 - width / 2)
        y: Math.max(root.height * 0.07, root.cy - root.doorR * 1.0 - height / 2)
    }

    // the assembly standing on the floor
    Canvas {
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            ctx.save();
            ctx.translate(root.cx + root.doorR * 0.12, root.floorY);
            ctx.scale(1, 0.17);
            var g = ctx.createRadialGradient(0, 0, 0, 0, 0, root.doorR * 1.7);
            g.addColorStop(0, "rgba(0,0,0,0.95)");
            g.addColorStop(0.5, "rgba(0,0,0,0.6)");
            g.addColorStop(1, "rgba(0,0,0,0)");
            ctx.fillStyle = g;
            ctx.beginPath();
            ctx.arc(0, 0, root.doorR * 1.7, 0, 2 * Math.PI);
            ctx.fill();
            ctx.restore();
        }
    }

    Frame {
        doorR: root.doorR
        bolts: root.boltCount
        brass: root.brass
        lightAngle: root.lightAngle
        legend: root.hostName || "VAULT"
        serial: "NO. 4471"
        fontFamily: root.face
        x: root.cx - width / 2
        y: root.cy - height / 2
    }

    // what is behind the door
    Item {
        id: doorway
        width: root.doorR * 2
        height: width
        x: root.cx - root.doorR
        y: root.cy - root.doorR
        Canvas {
            anchors.fill: parent
            antialiasing: true
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var c = width / 2;
                ctx.beginPath();
                ctx.arc(c, c, c, 0, 2 * Math.PI);
                var g = ctx.createRadialGradient(c * 0.82, c * 0.78, 0, c, c, c);
                g.addColorStop(0.00, "#fff4da");
                g.addColorStop(0.35, "#f0c488");
                g.addColorStop(0.72, "#9a6a33");
                g.addColorStop(1.00, "#2c1b0b");
                ctx.fillStyle = g;
                ctx.fill();
            }
        }
        Rectangle {   // stays dark until the door starts to move
            anchors.fill: parent
            radius: width / 2
            color: "#040405"
            opacity: 1 - root.lightUp
        }
    }

    // ---------- the door ----------
    Item {
        id: door
        width: root.doorR * 2
        height: width
        x: root.cx - root.doorR
        y: root.cy - root.doorR
        transform: [
            Translate { x: root.shakeX },
            Rotation {
                origin.x: 0
                origin.y: door.height / 2
                axis { x: 0; y: 1; z: 0 }
                angle: root.doorAngle
            }
        ]

        // locking bolts (under the face, so they disappear into it as they withdraw)
        Repeater {
            model: root.boltCount
            delegate: Item {
                width: door.width
                height: door.height
                rotation: index * (360 / root.boltCount) + 180 / root.boltCount
                readonly property real out: root.boltOut(index)
                Item {
                    width: root.doorR * 0.082
                    height: root.doorR * 0.145
                    x: (parent.width - width) / 2
                    y: root.doorR - (root.doorR * (0.955 + 0.145 * parent.out)) - height / 2

                    // the shadow it drops into the socket, so it reads as seated
                    // rather than laid on top of the bezel
                    Repeater {
                        model: 3
                        delegate: Rectangle {
                            anchors.centerIn: parent
                            width: parent.width + (index + 1) * root.doorR * 0.012
                            height: parent.height + (index + 1) * root.doorR * 0.008
                            radius: width * 0.4
                            color: "#000000"
                            opacity: 0.3
                        }
                    }
                    Rectangle {   // the shaft, round bar stock
                        anchors.fill: parent
                        radius: width * 0.2
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.00; color: "#090a0c" }
                            GradientStop { position: 0.26; color: "#7d848c" }
                            GradientStop { position: 0.46; color: "#4b5158" }
                            GradientStop { position: 1.00; color: "#0c0e11" }
                        }
                        border.color: "#060709"
                        border.width: 1
                    }
                    Rectangle {   // the brass collar it shoulders against
                        width: parent.width * 1.3
                        height: parent.height * 0.15
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: -height * 0.15
                        radius: height * 0.3
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.darker(root.brass, 3.0) }
                            GradientStop { position: 0.3; color: root.brass }
                            GradientStop { position: 1.0; color: Qt.darker(root.brass, 2.6) }
                        }
                    }
                }
            }
        }

        DoorFace { doorR: root.doorR }

        Tumbler {
            outerR: root.doorR * 0.878; innerR: root.doorR * 0.735
            anchors.centerIn: parent
            style: "scale"
            notches: root.outerNotches
            ticks: 100
            majorEvery: 10
            glyphs: ["0", "10", "20", "30", "40", "50", "60", "70", "80", "90"]
            base: "#6f757d"
            fontFamily: root.face
            step: root.outerStep
            direction: 1
            jitter: Math.sin(root.jamT * Math.PI * 22) * root.jamEnv * 3
        }
        Tumbler {
            outerR: root.doorR * 0.676; innerR: root.doorR * 0.548
            anchors.centerIn: parent
            style: "numerals"
            notches: root.midNotches
            ticks: 40
            majorEvery: 5
            glyphs: ["0", "5", "10", "15", "20", "25", "30", "35"]
            base: "#7e6338"
            fontFamily: root.face
            step: root.midStep
            direction: -1
            jitter: Math.sin(root.jamT * Math.PI * 26 + 1.3) * root.jamEnv * 4
        }
        Tumbler {
            outerR: root.doorR * 0.505; innerR: root.doorR * 0.4
            anchors.centerIn: parent
            style: "holes"
            notches: root.innerNotches
            base: "#575d65"
            step: root.innerStep
            direction: 1
            jitter: Math.sin(root.jamT * Math.PI * 30 + 2.1) * root.jamEnv * 5
        }

        // index: the fixed mark the tumblers line up under
        Canvas {
            anchors.fill: parent
            antialiasing: true
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var c = width / 2, R = root.doorR;
                // a brass wedge let into the lip
                ctx.beginPath();
                ctx.moveTo(c - R * 0.032, c - R * 0.975);
                ctx.lineTo(c + R * 0.032, c - R * 0.975);
                ctx.lineTo(c, c - R * 0.885);
                ctx.closePath();
                var g = ctx.createLinearGradient(c, c - R * 0.975, c, c - R * 0.885);
                g.addColorStop(0, Qt.lighter(root.brass, 1.45));
                g.addColorStop(1, Qt.darker(root.brass, 1.9));
                ctx.fillStyle = g;
                ctx.fill();
                ctx.strokeStyle = "rgba(0,0,0,0.65)";
                ctx.lineWidth = Math.max(1, R * 0.004);
                ctx.stroke();
            }
        }
        Rectangle {   // the hairline carries the state of the lock
            width: Math.max(1, root.doorR * 0.005)
            height: root.doorR * 0.175
            x: (door.width - width) / 2
            y: root.doorR * 0.12
            color: root.lampNow
            opacity: root.phase === "idle" ? 0.3 : 0.75
            Behavior on color { ColorAnimation { duration: 200 } }
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        HubWheel {
            anchors.centerIn: parent
            doorR: root.doorR
            span: 24
            lit: root.phase === "open" ? 24 : Math.min(24, pw.text.length)
            lampColor: root.lampNow
            pulse: root.phase === "checking" || root.phase === "denied"
            spin: root.hubSpin
            initial: (root.displayName || root.userName || "?").charAt(0).toUpperCase()
            fontFamily: root.face
            brass: root.brass
            lightAngle: root.lightAngle
        }

        // One rake of light over the whole door, so the rings, the wheel and the
        // plate are all lit by the same lamp instead of each by its own.
        Canvas {
            anchors.fill: parent
            antialiasing: true
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var c = width / 2, R = root.doorR;
                var lx = Math.cos(root.lightAngle), ly = Math.sin(root.lightAngle);
                ctx.beginPath();
                ctx.arc(c, c, R, 0, 2 * Math.PI);
                ctx.clip();
                var g = ctx.createLinearGradient(c + lx * R, c + ly * R, c - lx * R, c - ly * R);
                g.addColorStop(0.00, "rgba(255,240,214,0.15)");
                g.addColorStop(0.28, "rgba(255,240,214,0.03)");
                g.addColorStop(0.52, "rgba(0,0,0,0.12)");
                g.addColorStop(0.80, "rgba(0,0,0,0.4)");
                g.addColorStop(1.00, "rgba(0,0,0,0.62)");
                ctx.fillStyle = g;
                ctx.fillRect(0, 0, width, height);
            }
        }

        // the face darkens as it turns away from the lamp
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "black"
            opacity: root.seg(root.openT, 0.5, 0.96) * 0.6
        }

        MouseArea {
            anchors.fill: parent
            onClicked: pw.forceActiveFocus()
        }
    }

    // vignette
    Canvas {
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var w = width, h = height;
            var g = ctx.createRadialGradient(w * 0.42, h * 0.45, Math.min(w, h) * 0.6, w * 0.42, h * 0.45, Math.max(w, h) * 0.85);
            g.addColorStop(0, "rgba(0,0,0,0)");
            g.addColorStop(1, "rgba(0,0,0,0.6)");
            ctx.fillStyle = g;
            ctx.fillRect(0, 0, w, h);
        }
    }

    // film grain over the whole scene: the one thing that stops a pile of
    // gradients from reading as a pile of gradients
    Image {
        anchors.fill: parent
        source: "assets/grain.png"
        fillMode: Image.Tile
        opacity: 0.05
    }

    // ---------- readout ----------
    Column {
        x: root.colX
        y: root.height * 0.125
        spacing: root.height * 0.006

        Text {
            text: root.hostName.toUpperCase()
            font.family: root.mono
            font.pixelSize: root.height * 0.0145
            font.letterSpacing: root.height * 0.0052
            color: "#6b737c"
        }
        Text {
            text: Qt.formatTime(root.now, "HH:mm")
            font.family: root.mono
            font.weight: Font.Light
            font.pixelSize: root.height * 0.086
            color: "#c3cad2"
        }
        Text {
            text: Qt.formatDate(root.now, "dddd d MMMM").toUpperCase()
            font.family: root.mono
            font.pixelSize: root.height * 0.0155
            font.letterSpacing: root.height * 0.0034
            color: "#7b838c"
        }
    }

    Column {
        id: identity
        x: root.colX
        y: root.cy - height / 2
        spacing: root.height * 0.014

        Rectangle {
            width: root.height * 0.11
            height: Math.max(1, root.height * 0.0022)
            color: root.brass
            opacity: 0.75
        }

        Row {
            spacing: root.height * 0.018
            Text {
                visible: users.count > 1
                anchors.verticalCenter: parent.verticalCenter
                text: "‹"
                font.family: root.mono
                font.pixelSize: root.height * 0.034
                color: "#6f777f"
                MouseArea { anchors.fill: parent; anchors.margins: -12; onClicked: root.cycleUser(-1) }
            }
            Text {
                id: nameLabel
                anchors.verticalCenter: parent.verticalCenter
                text: root.displayName || root.userName || "No users"
                font.family: root.face
                font.pixelSize: root.height * 0.058
                color: "#e2d9c8"
            }
            Text {
                visible: users.count > 1
                anchors.verticalCenter: parent.verticalCenter
                text: "›"
                font.family: root.mono
                font.pixelSize: root.height * 0.034
                color: "#6f777f"
                MouseArea { anchors.fill: parent; anchors.margins: -12; onClicked: root.cycleUser(1) }
            }
        }

        Item { width: 1; height: root.height * 0.022 }

        Text {
            id: statusLabel
            text: {
                if (root.phase === "checking") return "TRYING THE LOCK";
                if (root.phase === "denied") return "THE LOCK DID NOT TURN";
                if (root.phase === "open") return "UNSEALED";
                if (pw.text.length > 0) return "ENTER TO TRY IT";
                return "SET THE COMBINATION";
            }
            font.family: root.mono
            font.pixelSize: root.height * 0.0165
            font.letterSpacing: root.height * 0.0042
            color: root.phase === "denied" ? root.lampBad
                 : root.phase === "open" ? root.lampGood
                 : (pw.text.length > 0 ? root.lampIdle : "#8d959e")
            Behavior on color { ColorAnimation { duration: 200 } }
        }

        Item { width: 1; height: root.height * 0.012 }

        Row {
            spacing: root.height * 0.012
            opacity: root.phase === "idle" ? 1 : 0.35
            Behavior on opacity { NumberAnimation { duration: 200 } }
            Text {
                visible: sessions.count > 1
                anchors.verticalCenter: parent.verticalCenter
                text: "‹"
                font.family: root.mono
                font.pixelSize: root.height * 0.018
                color: "#5f666e"
                MouseArea { anchors.fill: parent; anchors.margins: -12; onClicked: root.cycleSession(-1) }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: (root.sessionName || "Default session").toUpperCase()
                font.family: root.mono
                font.pixelSize: root.height * 0.0145
                font.letterSpacing: root.height * 0.0032
                color: "#848d97"
            }
            Text {
                visible: sessions.count > 1
                anchors.verticalCenter: parent.verticalCenter
                text: "›"
                font.family: root.mono
                font.pixelSize: root.height * 0.018
                color: "#5f666e"
                MouseArea { anchors.fill: parent; anchors.margins: -12; onClicked: root.cycleSession(1) }
            }
        }

        Row {
            spacing: root.height * 0.009
            opacity: (typeof keyboard !== "undefined" && keyboard && keyboard.capsLock) ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 150 } }
            Rectangle {
                width: root.height * 0.009; height: width; radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: root.lampIdle
            }
            Text {
                text: "CAPS LOCK"
                font.family: root.mono
                font.pixelSize: root.height * 0.0135
                font.letterSpacing: root.height * 0.0032
                color: root.lampIdle
            }
        }
    }

    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: root.width * 0.035
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.height * 0.052
        spacing: root.height * 0.022
        PowerButton {
            kind: "sleep"; label: "SLEEP"; fontFamily: root.mono; brass: root.brass
            width: root.height * 0.038; height: width
            visible: typeof sddm !== "undefined" && sddm.canSuspend
            onClicked: sddm.suspend()
        }
        PowerButton {
            kind: "restart"; label: "RESTART"; fontFamily: root.mono; brass: root.brass
            width: root.height * 0.038; height: width
            visible: typeof sddm !== "undefined" && sddm.canReboot
            onClicked: sddm.reboot()
        }
        PowerButton {
            kind: "power"; label: "SHUT DOWN"; fontFamily: root.mono; brass: root.brass
            width: root.height * 0.038; height: width
            visible: typeof sddm !== "undefined" && sddm.canPowerOff
            onClicked: sddm.powerOff()
        }
    }

    // ---------- input ----------
    TextInput {
        id: pw
        objectName: "pw"
        width: 1
        height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        readOnly: root.phase !== "idle"
        onTextChanged: root.typed(text.length)
        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.submit(); event.accepted = true;
            } else if (event.key === Qt.Key_Escape) {
                if (root.phase === "idle") { root.clearPassword(); root.sound("untick"); }
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                root.cycleUser(-1); event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                root.cycleUser(1); event.accepted = true;
            } else if (event.key === Qt.Key_F2) {
                root.cycleSession(event.modifiers & Qt.ShiftModifier ? -1 : 1); event.accepted = true;
            }
        }
    }

    Loader {
        id: sfx
        active: root.soundOn
        source: "SoundFx.qml"
        onLoaded: item.volume = root.soundVolume
    }

    // final wash of light as the door clears
    Rectangle {
        anchors.fill: parent
        color: "#fff1d8"
        opacity: root.flood
        visible: opacity > 0
    }

    Component.onCompleted: pw.forceActiveFocus()
}
