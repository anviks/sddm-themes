# Cold Boot: an SDDM login screen

A curved CRT in a dark room. It warms up, runs a POST over this machine's real
hardware, and drops to a login prompt. Your password comes back as a scrolling
hex dump. Get it right and the screen decrypts itself and the tube collapses
into your session; get it wrong and the picture tears itself apart.

## Requirements
- SDDM 0.21 or newer, built with Qt 6 (`sddm-greeter-qt6`)
- Optional: QtMultimedia (sounds). Without it the greeter runs silent.
- Optional: a working GPU driver. The curvature, scan lines, grille and bloom
  are one compiled shader; if it is missing or the driver refuses it the theme
  falls back to a flat screen that still has scan lines, glow and a vignette.
  Software rendering (a VM on llvmpipe, say) usually lands on the flat path.

## Install
    sudo cp -r coldboot /usr/share/sddm/themes/coldboot
    sudo mkdir -p /etc/sddm.conf.d
    printf '[Theme]\nCurrent=coldboot\n' | sudo tee /etc/sddm.conf.d/theme.conf

Two files are not in the source tree, because they are built:

    # the tube, compiled for your Qt (qsb ships with qtshadertools)
    qsb --glsl "100es,120,150,330" -o shaders/crt.frag.qsb shaders/crt.frag

    # the POST face: any monospace TTF, but it wants IBM VGA
    cp Mx437_IBM_VGA_9x16.ttf fonts/crt.ttf

Without the first the theme uses flat glass; without the second it falls back
to whatever `monospace` resolves to.

## The hardware on the POST screen
`tools/coldboot-hwinfo.sh` writes the facts to `/run/coldboot/` just before the
display manager starts. Run it from a systemd unit ordered `Before=` your
display manager (the NixOS module in this repository does this for you).

It writes the same data twice, on purpose:

| file | read by | note |
|---|---|---|
| `hwinfo.qml` | `Qt.createComponent` | tried first; always allowed |
| `hwinfo.json` | `XMLHttpRequest` | needs `QML_XHR_ALLOW_FILE_READ=1` in the greeter's environment, which Qt 6 requires for any local file |

With neither, the POST still runs on what the greeter knows by itself: host
name, video mode, monitor model, the user list and the clock.

## Controls
- Any key during the POST: skip the rest of it
- Type: each keystroke pushes one or two random bytes into the hex echo
- Enter: try the password. Esc: clear it
- F1 (Shift+F1) user, F2 (Shift+F2) session, F12 power
- The buttons in the chin: sleep, restart, shut down -- each collapses the tube
  first

The hex is an echo, not a cipher. The bytes come from a random stream and have
nothing to do with what you typed; only the number of them follows your
keystrokes.

## Settings (theme.conf)
| key | default | notes |
|---|---|---|
| phosphorColor, successColor, errorColor, warnColor, shellColor | | hex colours |
| brand, model | VixOS, CB-1987 | what the case says; `brand` defers to os-release NAME when the hardware file is there |
| postSpeed | 1.0 | POST playback speed; 0 skips it |
| columns | 80 | terminal width |
| hwinfo | /run/coldboot/hwinfo.json | the `.qml` sidecar is looked for next to it |
| shader | true | false for flat glass |
| curvature, scanlineDensity, scanDepth, maskDepth, glow, aberration, vignette, flicker | | the tube |
| sound, soundVolume | true, 0.5 | |

Put overrides in `theme.conf.user` next to `theme.conf` so updates don't
overwrite them.

## Preview without logging out
    sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/coldboot

Test mode can't check passwords, so Enter sits in "verifying key material" for
nine seconds and then reports a failure.

## Known limits
- SDDM may close the greeter the moment your session starts, which can cut the
  collapse short. The cascade always plays.
- Audio often isn't available to the greeter user; set `sound=false` if the log
  fills with warnings.
- The POST reads better at 80 columns; very wide screens get a wide terminal
  rather than a bigger one.

## Credits
Mx437 IBM VGA 9x16 from the Ultimate Oldschool PC Font Pack by VileR,
CC BY-SA 4.0. Sounds are synthesised by `tools/make-sounds.py`.
