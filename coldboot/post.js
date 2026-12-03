// The POST sequence.
//
// Builds a list of steps for Main.qml to play back. Everything in here that
// looks like a number is a real one where the system could be asked for it:
// hw.* comes from /run/coldboot/hwinfo.json, env.* from the greeter itself.
// Only the manufacturer is invented.
//
// Steps:
//   { k: "line",   t, c, d }  print a row, then wait d ms
//   { k: "append", t, c, d }  add to the row already being printed
//   { k: "type",   t, c, d }  print a row one character at a time, d ms each
//   { k: "mem",    n, d }     run the memory count up to n KiB over d ms
//   { k: "wait",   d }
//   { k: "clear" }
//   { k: "sound",  t }

.pragma library

function esc(s) {
    return String(s === undefined || s === null ? "" : s)
        .replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

function label(text, width) {
    var s = String(text);
    while (s.length < width) s += " ";
    return s;
}

function tint(text, color) {
    return "<font color=\"" + color + "\">" + text + "</font>";
}

// hw:  Hardware.qml
// env: { brand, host, user, session, video, time, date, users, sessions }
// p:   { fg, dim, ok, warn, err, hot }
function script(hw, env, p) {
    var out = [];
    var L = 18;

    function line(t, c, d) { out.push({ k: "line", t: t, c: c, d: d === undefined ? 16 : d }); }
    function add(t, c, d) { out.push({ k: "append", t: t, c: c, d: d === undefined ? 16 : d }); }
    function wait(d) { out.push({ k: "wait", d: d }); }
    function field(name, value, d) {
        line(label(name, L) + ": " + esc(value), p.fg, d);
    }
    // A detection line: the label, a pause, then what was found.
    function probe(name, value, found, d) {
        line(label(name, L) + ": ", p.fg, d === undefined ? 62 : d);
        add(esc(value), found === false ? p.dim : p.hot, 18);
    }

    out.push({ k: "sound", t: "beep" });

    line(esc(env.brand) + " Modular BIOS v" + esc(hw.str("biosVersion", "26.05")) +
         ", Cold Boot ROM", p.hot, 37);
    line("Copyright (C) 1987-" + esc(env.year) + " Vixen Microsystems, Inc.", p.dim, 24);
    line("");
    if (hw.has("board")) line(esc(hw.str("board")), p.fg, 24);
    if (hw.has("firmware")) line(esc(hw.str("firmware")), p.dim, 50);
    line("");

    field("Main Processor", hw.str("cpu", "Unidentified CPU"), 50);
    var cores = hw.num("cores", 0), threads = hw.num("threads", 0), mhz = hw.num("mhz", 0);
    var speed = (mhz > 0 ? Math.round(mhz) + " MHz" : "unknown speed");
    if (cores > 0) speed += "  (" + cores + " cores / " + threads + " threads)";
    field("Clock Speed", speed, 37);

    var memKb = hw.num("memKb", 0);
    if (memKb > 0) {
        line(label("Memory Test", L) + ": ", p.fg, 12);
        out.push({ k: "mem", n: memKb, d: 520 });
        add("  " + tint("OK", p.ok), p.fg, 66);
    } else {
        field("Memory Test", "skipped by CMOS setting", 37);
    }
    if (hw.has("swapMb")) field("Swap Area", hw.str("swapMb") + " MB", 24);
    line("");

    var disks = hw.list("disks");
    var slots = ["Primary Master", "Primary Slave", "Secondary Master", "Secondary Slave"];
    for (var i = 0; i < slots.length; i++) {
        if (i < disks.length) {
            var dk = disks[i];
            probe(slots[i], (dk.model || dk.name || "disk") + "  " + (dk.size || ""), true);
        } else if (i < 2) {
            probe(slots[i], "none", false, 37);
        }
    }

    var gpus = hw.list("gpus");
    probe("Display Adapter", gpus.length ? gpus[0] : "generic VGA", gpus.length > 0);
    if (gpus.length > 1) probe("Display Adapter", gpus[1], true, 33);
    probe("Video Mode", env.video, true, 37);

    var nics = hw.list("nics");
    if (nics.length) {
        var n = nics[0];
        probe("Network Adapter", n.name + " (" + (n.speed || "link") + ", " + (n.state || "?") + ")",
              n.state === "up");
    } else {
        probe("Network Adapter", "none detected", false, 37);
    }

    probe("USB Controllers", hw.has("usb") ? hw.str("usb") : "initialised", true, 50);
    line("");

    field("System Time", env.time + "  " + env.date, 24);
    field("Kernel Image", "Linux " + hw.str("kernel", "unknown") + " " + hw.str("arch", ""), 24);
    field("Boot Volume", hw.str("root", "/"), 24);
    line("");
    line(label("Boot Device Priority", 0) + ": " + esc(hw.str("bootOrder", "DISK / USB / NETWORK")),
         p.dim, 134);
    line(tint("Press &lt;DEL&gt; to enter SETUP, &lt;F12&gt; for boot menu", p.dim), p.dim, 176);

    // ---- second screen: the system actually coming up --------------------
    out.push({ k: "clear" });
    out.push({ k: "sound", t: "clack" });

    var gen = hw.str("generation", "");
    line("Loading " + esc(env.brand) + (gen !== "" ? " generation " + esc(gen) : "") + " ", p.fg, 58);
    add("........... ", p.dim, 92);
    add(tint("ok", p.ok), p.fg, 66);
    line("");

    var boot = [
        ["0.000000", "Linux version " + hw.str("kernel", "") + " (" + env.brand.toLowerCase() + "@" + env.host + ")"],
        ["0.184310", "Command line: ro quiet splash"],
        ["0.512774", "Memory: " + (memKb > 0 ? Math.round(memKb / 1024) + "MB" : "available") + " total"],
        ["0.903155", "systemd[1]: Reached target Cold Boot."],
        ["1.241990", "coldboot: tube warm, vertical hold locked"],
        ["1.556203", "coldboot: phosphor at nominal, terminal on tty1"]
    ];
    for (var b = 0; b < boot.length; b++) {
        line(tint("[ " + boot[b][0] + "] ", p.dim) + esc(boot[b][1]), p.fg, 45);
    }
    line("");
    line(esc(hw.str("os", env.brand)) + " - " + esc(env.host) + " - tty1", p.fg, 84);
    line("");

    return out;
}
