# SDDM themes

Two login screens, each a complete SDDM theme rather than a colour scheme laid
over someone else's layout.

| | |
| --- | --- |
| [`vault/`](vault) | a bank-vault door. Typing turns the tumblers one notch per key; Enter lines them up and tries the lock. A wrong password jams the mechanism, the right one withdraws the bolts and swings the door open. |
| [`coldboot/`](coldboot) | a CRT running a POST over the machine's real hardware. The password comes back as a scrolling hex dump and the tube collapses into the session. |

Both need SDDM 0.21+ built against Qt 6. Each directory has its own README with
install instructions, settings and credits.

## Installing one

    sudo cp -r vault /usr/share/sddm/themes/vault
    sudo mkdir -p /etc/sddm.conf.d
    printf '[Theme]\nCurrent=vault\n' | sudo tee /etc/sddm.conf.d/theme.conf

## Previewing without logging out

    sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/vault

Test mode cannot check a password, so Enter hangs rather than logging in.

## On NixOS

They are packaged from this directory by the flow module in a separate config
repo, which hands SDDM the Qt modules the QML needs at greeter runtime and
installs the bundled fonts system-wide. Nothing here depends on that -- the
directories are plain SDDM themes.
