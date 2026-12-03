# Vault: an SDDM login screen

A bank-vault door instead of a login box. Typing turns the tumbler rings and
the gear train behind the inspection port, one notch per key. Enter lines the
tumblers up and tries the lock. A wrong password jams the mechanism; the right
one withdraws the bolts, spins the handwheel and swings the door open.

The door is lit by one lamp high on the left, and everything in the scene -- the
wall, the bezel, the rivets, the glass on the gearbox -- is shaded to agree with
it. The three rings are three different parts rather than three alphabets: a
graduated scale, a ring of figures, and a collar drilled for a pin wrench.

## Requirements
- SDDM 0.21 or newer, built with Qt 6 (`sddm-greeter-qt6`)
- Qt 6 QtQuick (always present with SDDM Qt6)
- Optional: QtMultimedia (sounds), QtQuick.Particles (dust). If either is
  missing that effect is skipped and the rest still works.

## Install
    sudo cp -r vault /usr/share/sddm/themes/vault
    sudo mkdir -p /etc/sddm.conf.d
    printf '[Theme]\nCurrent=vault\n' | sudo tee /etc/sddm.conf.d/theme.conf

## Preview without logging out
    sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/vault

Test mode can't check passwords, so pressing Enter leaves it in "Trying the
lock" for 9 seconds and then lets you type again.

## Controls
- Type: turns the tumblers. Backspace turns them back. Esc clears.
- Enter: try the lock
- Up / Down (or the arrows beside the name): switch user
- F2 / Shift+F2 (or the arrows beside the session): switch session
- Bottom right: sleep, restart, shut down

## Settings (theme.conf)
| Key | Default | Notes |
|---|---|---|
| sound | true | Mechanical sound effects |
| soundVolume | 0.6 | 0 to 1 |
| dust | true | Dust in the light shaft |
| doorScale | 1.0 | Door size |
| openDuration | 2400 | Opening sequence length, ms |
| brassColor, lampColor, successColor, errorColor | | Hex colours |

Put overrides in `theme.conf.user` next to `theme.conf` so updates don't
overwrite them.

## Known limits
- SDDM may close the greeter as soon as your session starts, which can cut the
  door swing short on fast machines. The bolts and handle always play.
- Audio often isn't available to the greeter user; set `sound=false` if you get
  log warnings.
- The combination gauge fills over the first 24 characters and then stays full.

## Credits
Cinzel typeface by Natanael Gama, SIL Open Font License (fonts/OFL.txt). The
readout is set in whichever of JetBrains Mono or DejaVu Sans Mono the greeter
has. Grain and grime textures are generated noise.
Sounds are synthesised for this theme.
