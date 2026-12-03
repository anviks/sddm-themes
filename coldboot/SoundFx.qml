import QtQuick
import QtMultimedia

// Loaded through a Loader so the theme still works if QtMultimedia is missing.
Item {
    id: fx
    property real volume: 0.5

    SoundEffect { id: beep;    source: "sounds/beep.wav";    volume: fx.volume * 0.7 }
    SoundEffect { id: clack;   source: "sounds/clack.wav";   volume: fx.volume * 0.45 }
    SoundEffect { id: buzz;    source: "sounds/buzz.wav";    volume: fx.volume }
    SoundEffect { id: degauss; source: "sounds/degauss.wav"; volume: fx.volume * 0.9 }
    SoundEffect { id: snap;    source: "sounds/snap.wav";    volume: fx.volume * 0.9 }
    SoundEffect { id: decrypt; source: "sounds/decrypt.wav"; volume: fx.volume * 0.8 }

    function play(name) {
        var m = { "beep": beep, "clack": clack, "buzz": buzz,
                  "degauss": degauss, "snap": snap, "decrypt": decrypt };
        var sound = m[name];
        if (!sound) return;
        sound.stop();
        sound.play();
    }
}
