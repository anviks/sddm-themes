import QtQuick
import QtMultimedia

// Loaded through a Loader so the theme still works if QtMultimedia is missing.
Item {
    property real volume: 0.6
    SoundEffect { id: tick;   source: "sounds/tick.wav";   volume: parent.volume * 0.7 }
    SoundEffect { id: untick; source: "sounds/untick.wav"; volume: parent.volume * 0.6 }
    SoundEffect { id: clunk;  source: "sounds/clunk.wav";  volume: parent.volume }
    SoundEffect { id: jam;    source: "sounds/jam.wav";    volume: parent.volume * 0.8 }
    SoundEffect { id: open;   source: "sounds/open.wav";   volume: parent.volume }

    function play(name) {
        var m = { "tick": tick, "untick": untick, "clunk": clunk, "jam": jam, "open": open };
        var fx = m[name];
        if (!fx) return;
        fx.stop();
        fx.play();
    }
}
