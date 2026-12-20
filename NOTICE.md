# Third-party notices

CaxolOS's own files (scripts, configs, theme, logo) are by the CaxolOS authors. Add a LICENSE file of your choice for them.

**Included in this repository**
- `overlay/usr/share/icons/CaxolOS-Dark/`: folder icons recoloured from [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme)
  (GPL-3.0). They stay under GPL-3.0; see `LICENSE-NOTE` in that folder. Regenerate them with `scripts/make-icons.py`.
- `overlay/usr/share/plymouth/themes/caxolos/wordmark.png`: the word "CaxolOS" rendered in the [Inter](https://rsms.me/inter/) typeface (SIL OFL 1.1). Only the rendered image is included, not the font.

**Not included (downloaded or built at build time)**
- The archiso releng profile, Arch Linux packages, KDE Plasma, Papirus (full theme), JetBrains Mono Nerd Font, Plymouth, SDDM: installed from Arch repositories into the ISO.
- `brave-bin` and `calamares`: built by `scripts/build-local-repo.sh` from the AUR.

Arch Linux, KDE, Plasma, Brave, Discord and other names are trademarks of their owners. CaxolOS is not affiliated with them.
This file is a plain summary, not legal advice.
