// Cold Boot: the glass.
//
// Everything the login screen draws goes through here once: the picture is
// bent around a tube, split into phosphor stripes, scanned, bloomed, and --
// when the password is wrong -- torn apart. Compiled to crt.frag.qsb with
// qsb(1); see the README next to the theme.

#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

// The terminal, rendered to a texture, and the same thing at quarter size.
// The small one is the glow: a linear downscale is already a cheap blur, so
// four taps on it beat sixteen taps on the sharp one.
layout(binding = 1) uniform sampler2D src;
layout(binding = 2) uniform sampler2D bloomSrc;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 pixelStep;      // 1 / texture size, so we can talk in source pixels
    float curvature;     // how far the tube bulges
    float scanlines;     // how many scan lines fit top to bottom
    float scanDepth;     // 0 flat, 1 black between the lines
    float maskDepth;     // aperture grille strength
    float glow;          // phosphor bloom
    float aberration;    // colour fringing towards the corners
    float vignette;      // corner falloff
    float flicker;       // mains hum on the brightness
    float brightness;    // driven by the power-on and power-off ramps
    float glitch;        // decryption cascade: block tears and colour split
    float tear;          // access denied: horizontal slices come apart
    float roll;          // vertical hold slipping
    float time;          // seconds, for anything that has to move
};

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

float hash21(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

// Barrel distortion. The tube is flatter across than it is down, hence the
// different divisors.
vec2 curve(vec2 uv) {
    uv = uv * 2.0 - 1.0;
    vec2 off = abs(uv.yx) / vec2(5.0, 4.0);
    uv += uv * off * off * curvature;
    return uv * 0.5 + 0.5;
}

void main() {
    vec2 uv = curve(qt_TexCoord0);

    // --- vertical hold --------------------------------------------------
    if (roll != 0.0) {
        uv.y = fract(uv.y + roll);
    }

    // --- screen tearing: a few horizontal slices slide sideways ---------
    if (tear > 0.0) {
        float band = floor(uv.y * 54.0);
        float frame = floor(time * 24.0);
        float pick = hash21(vec2(band, frame));
        float on = step(1.0 - tear * 0.8, pick);
        float amt = (hash21(vec2(band * 1.7, frame + 11.0)) - 0.5) * tear * 0.16;
        uv.x += amt * on;
        // the slice that moved also loses sync vertically
        uv.y += amt * 0.05 * on;
    }

    // --- cascade glitch: square blocks jump, the whole frame shivers -----
    if (glitch > 0.0) {
        vec2 cell = floor(uv * vec2(18.0, 26.0));
        float frame = floor(time * 30.0);
        float pick = hash21(cell + frame * 7.0);
        if (pick > 1.0 - glitch * 0.35) {
            uv.x += (hash21(cell * 3.1 + frame) - 0.5) * 0.09 * glitch;
        }
        uv.y += (hash11(frame) - 0.5) * 0.004 * glitch;
    }

    // Past the edge of the tube there is no picture, only the inside of the
    // bezel, which is already drawn behind us.
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
        fragColor = vec4(0.0, 0.0, 0.0, 1.0) * qt_Opacity;
        return;
    }

    // --- the beam misses by a hair towards the corners ------------------
    vec2 d = uv - 0.5;
    float ab = aberration * (0.25 + dot(d, d) * 2.4) + glitch * 0.010 + tear * 0.004;
    vec3 col;
    col.r = texture(src, clamp(uv + vec2(ab, 0.0), 0.0, 1.0)).r;
    col.g = texture(src, uv).g;
    col.b = texture(src, clamp(uv - vec2(ab, 0.0), 0.0, 1.0)).b;

    // --- phosphor glow ---------------------------------------------------
    if (glow > 0.0) {
        vec2 r = pixelStep * 3.0;
        vec3 b = texture(bloomSrc, uv).rgb * 2.0;
        b += texture(bloomSrc, clamp(uv + vec2(r.x, 0.0), 0.0, 1.0)).rgb;
        b += texture(bloomSrc, clamp(uv - vec2(r.x, 0.0), 0.0, 1.0)).rgb;
        b += texture(bloomSrc, clamp(uv + vec2(0.0, r.y), 0.0, 1.0)).rgb;
        b += texture(bloomSrc, clamp(uv - vec2(0.0, r.y), 0.0, 1.0)).rgb;
        b /= 6.0;
        col += b * b * glow * 2.2;   // squared, so only lit pixels bloom
    }

    // --- scan lines ------------------------------------------------------
    float s = 0.5 + 0.5 * cos(uv.y * scanlines * 6.2831853);
    col *= mix(1.0, s, scanDepth);

    // --- aperture grille: red, green and blue stripes, three pixels wide --
    if (maskDepth > 0.0) {
        float px = uv.x / max(pixelStep.x, 1e-6);
        float m = mod(px, 3.0);
        float lo = 1.0 - maskDepth;
        vec3 mask = m < 1.0 ? vec3(1.0, lo, lo)
                  : (m < 2.0 ? vec3(lo, 1.0, lo) : vec3(lo, lo, 1.0));
        col *= mask;
        col *= 1.0 + maskDepth * 0.55;   // put back the light the mask ate
    }

    // --- a rolling band of interference, very faint -----------------------
    col *= 1.0 + 0.025 * sin((uv.y + time * 0.12) * 42.0);

    // --- mains flicker ----------------------------------------------------
    col *= 1.0 + flicker * (hash11(floor(time * 50.0)) - 0.5);

    // --- the glass is darker at the rim ----------------------------------
    col *= 1.0 - vignette * dot(d, d) * 1.7;
    float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
    col *= smoothstep(0.0, 0.015, edge);

    // The mask and the scan lines together eat about a fifth of the light;
    // give it back, or the tube reads as a dark grey rectangle.
    col *= 1.18 * brightness;

    fragColor = vec4(max(col, vec3(0.0)), 1.0) * qt_Opacity;
}
