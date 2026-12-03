import QtQuick
import QtQuick.Particles

// Dust drifting through the shaft of light. Loaded through a Loader so the theme
// still works if the QtQuick.Particles module is missing.
Item {
    id: dust
    property url sprite: ""

    ParticleSystem { id: sys }

    ImageParticle {
        system: sys
        source: dust.sprite
        alpha: 0.55
        alphaVariation: 0.35
        entryEffect: ImageParticle.Fade
    }

    Emitter {
        system: sys
        anchors.fill: parent
        emitRate: Math.max(6, dust.width / 90)
        lifeSpan: 9000
        lifeSpanVariation: 3000
        size: Math.max(3, dust.height * 0.004)
        sizeVariation: Math.max(2, dust.height * 0.004)
        velocity: AngleDirection {
            angle: 35
            angleVariation: 40
            magnitude: dust.height * 0.012
            magnitudeVariation: dust.height * 0.01
        }
    }

    Wander {
        system: sys
        anchors.fill: parent
        xVariance: dust.width * 0.02
        pace: 30
    }
}
