# Passation : tout installer sur le second ThinkPad (CachyOS, GNOME)

> Pour l'agent Claude Code qui tourne sur ce ThinkPad. Écrit le 19 décembre 2026 par la session
> Claude Code du T490, qui a construit cette config. Tu n'as ni cette conversation ni sa mémoire :
> tout est ici. Lis le document en entier avant de modifier quoi que ce soit.
> Fichier temporaire, à supprimer du dépôt une fois l'installation terminée.
> `HANDOFF-desktop.md` concerne une autre machine (le PC fixe) : ignore-le.

## Objectif

L'utilisateur change de PC portable. Le nouveau doit avoir le même bureau et les mêmes
applications que l'ancien :

- **Le bureau :** SwayFX, avec Quickshell pour la barre, le launcher, les menus, les notifications,
  le verrouillage et l'agent polkit. Un sélecteur de thèmes recolore tout (`Super+Shift+T`).
- **La référence :** le ThinkPad T490 (Debian 13, hostname `T490`), où tout fonctionne.
- **Le point de départ :** CachyOS avec GNOME, rien de configuré. Le modèle exact, le GPU, l'écran,
  le hostname et le nom d'utilisateur ne sont **pas connus** : relève-les à l'étape 1.

Le dépôt https://github.com/Anthoxoo/SwayFxDotfiles est **public**, avec une seule branche,
`master`, partagée par toutes les machines. `README.md` et `themes/README.md` complètent ce document.

## Règles

1. **Langue.** Réponds en français. L'interface, le code et les README restent en anglais.
2. **Aucun secret dans le dépôt.** Ne commite, n'affiche et n'envoie jamais :
   - `quickshell/ical.conf` et `quickshell/google-oauth-client.json` ;
   - `~/.local/state/quickshell/gtasks-token.json` ;
   - un identifiant Mozilla (AMO), une clé, l'e-mail ou le compte Tailscale de l'utilisateur.

   Relis `git status` avant chaque commit. Ne demande jamais un mot de passe dans le chat.
3. **`sudo` et connexions : c'est l'utilisateur.** Donne-lui les commandes `sudo` à lancer dans son
   terminal. Il se connecte aussi lui-même à ses comptes.
4. **Demande son avis** avant de pousser, de désinstaller quelque chose ou de passer à une étape qui
   change sa session.
5. **Garde GNOME et GDM** jusqu'à ce que la session SwayFX soit validée. C'est l'issue de secours.
6. **Pas de branche par machine.** Les différences vont dans les fichiers communs, sans casser les
   lignes du T490 ni du PC fixe (`DP-1`).
7. **`~/.config` fait foi.** On modifie la config en service, on teste, on recopie dans le dépôt
   (section « Updating the repo » du README), on commite, puis on demande avant de pousser. Fais
   `git fetch` d'abord : d'autres machines poussent sur `master`.
8. **Aucun thème clair**, jamais. Si tu changes de thème ou de fond d'écran pour un test, remets
   ensuite ceux de l'utilisateur.
9. **Ne rapporte que ce que tu as vérifié.**

## 1. État des lieux (lecture seule)

```sh
whoami; hostname; echo $SHELL; localectl status
cat /sys/devices/virtual/dmi/id/product_version                 # modèle du ThinkPad
lspci | grep -iE 'vga|3d|network'; free -h; df -h /
for d in /sys/class/drm/card*-*/; do echo "$d $(cat $d/status) $(head -1 $d/modes)"; done
systemctl status display-manager | head -3                      # GDM attendu
systemctl is-enabled NetworkManager bluetooth power-profiles-daemon ufw
pacman -Q sway swayfx quickshell tuned-ppd mako waybar paru 2>/dev/null
ls -la ~/.config | grep -- '->'                                 # dossiers en lien symbolique ?
ls ~/.oh-my-zsh /usr/share/oh-my-zsh 2>/dev/null | head -3
```

Résume le résultat à l'utilisateur et pose tes questions **en une seule fois** :

- Quel navigateur : Firefox (comme sur le T490) ou Zen (comme sur le PC fixe) ?
- Le lot « jeux » est-il voulu sur ce PC ?
- Quelles applications du lot « à demander » (étape 2) veut-il ?
- Touchpad : veut-il le clic par tapotement et le défilement naturel ? Sur le T490 ils sont
  désactivés, alors qu'il a pu s'y habituer sous GNOME.

## 2. Paquets

Les noms ont été vérifiés le 19 décembre 2026 dans les dépôts Arch, CachyOS, AUR et Flathub. Aucune
installation n'a été testée sur CachyOS. En cas d'échec, cherche avec `paru -Ss`.

### Le bureau (nécessaire à la config)

```sh
sudo pacman -Syu --needed swayfx quickshell swayidle swaylock alacritty xorg-xwayland \
    pipewire pipewire-pulse wireplumber bluez bluez-utils networkmanager upower \
    power-profiles-daemon python-gobject brightnessctl playerctl pamixer wlsunset \
    grim swappy wl-clipboard libnotify jq curl rsync python uv git zsh neovim zed btop \
    nautilus gvfs imagemagick papirus-icon-theme adw-gtk-theme breeze-cursors \
    ttf-jetbrains-mono-nerd noto-fonts noto-fonts-emoji \
    sddm xdg-desktop-portal-wlr xdg-desktop-portal-gtk gnome-keyring polkit-gnome
sudo systemctl enable --now bluetooth
```

- **`swayfx`** est dans le dépôt CachyOS (0.6.1) et remplace `sway`. Le T490 tourne en 0.4. Les
  réglages d'effets utilisés ici existent toujours en 0.6.1 d'après sa documentation, mais cette
  version n'a pas été testée depuis le T490.
- **`quickshell`** est en 0.3.2, la même version que sur le T490.
- **`power-profiles-daemon`** est en conflit avec `tuned-ppd`. Si `tuned-ppd` est déjà là, garde-le :
  il fournit la même interface.
- **`python-gobject`** est facultatif pour pacman, mais `powerprofilesctl` ne marche pas sans lui et
  le menu batterie l'appelle.
- **`papirus-icon-theme`** est indispensable : les icônes orange du dépôt sont des liens vers lui.
- **`swaylock`** et **`polkit-gnome`** ne servent que de secours.

### Les applications de l'utilisateur

```sh
sudo pacman -S --needed firefox firefox-i18n-fr chromium claude-desktop vesktop-bin localsend \
    proton-vpn-gtk-app tailscale obsidian drawio-desktop moonlight-qt \
    libreoffice-fresh libreoffice-fresh-fr apostrophe drawing vlc \
    seahorse pavucontrol nwg-look fastfetch bluetui wakeonlan flatpak
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak install flathub dev.aunetx.deezer
```

| Application | À savoir |
|---|---|
| Claude Desktop | dans le dépôt CachyOS |
| Vesktop | client Discord ; pas besoin du paquet `discord` |
| LocalSend | voir le pare-feu, étape 7 |
| Moonlight, Tailscale, wakeonlan | pour réveiller le PC fixe et y jouer à distance |
| Obsidian, draw.io, Moonlight | en Flatpak sur le T490, en paquet natif ici (`Super+S` gère les deux) |
| Deezer | en Flatpak, comme sur le T490 |

### Développement

```sh
sudo pacman -S --needed base-devel github-cli rustup go nodejs npm jdk21-openjdk jdk25-openjdk \
    cmake ninja meson lldb ripgrep fd claude-code github-copilot-cli \
    texlive-basic texlive-latex texlive-latexrecommended texlive-latexextra \
    texlive-fontsrecommended texlive-xetex texlive-langfrench
rustup default stable && rustup component add clippy rust-analyzer
```

Si Claude Code est déjà installé autrement (tu tournes dedans), retire `claude-code` de la liste.

### Jeux (si l'utilisateur les veut ici)

```sh
sudo pacman -S --needed steam lutris gamemode gamescope fuse2
flatpak install flathub org.vinegarhq.Sober      # Roblox
```

- Steam demande le pilote Vulkan 32 bits du GPU : `lib32-vulkan-intel` ou `lib32-vulkan-radeon`.
- **Ankama Launcher** (Dofus) est un AppImage du site d'Ankama. L'utilisateur le télécharge et le
  place dans `~/Applications/ankama-launcher.AppImage`. `fuse2` peut être nécessaire pour le lancer.
  Crée ensuite un `.desktop` avec `MimeType=x-scheme-handler/zaap;`, sinon la connexion depuis le
  navigateur ne revient pas au launcher.
- **brisage** est un outil Rust de l'utilisateur, dans un dépôt GitHub privé (`gh repo list`, une fois
  connecté). Son README explique l'installation : `cargo install --path crates/brisage-app`, puis les
  deux `.desktop`. `Super+Shift+N` le lance ; sans lui, ce raccourci ne fait rien.

### À demander, sans installer d'office

- `thunderbird`, `gimp`, `thunar` (avec `thunar-archive-plugin` et `thunar-volman`) ;
- `goldendict-ng` et `wlctl-bin`, tous deux sur l'AUR ;
- KDE Connect : `kdeconnect`.

### À ne pas installer

- **Les applications KDE du T490** (Dolphin, Okular, Gwenview, KCalc, Kate, KMail…) sont arrivées avec
  l'installation de Debian. Les équivalents GNOME sont déjà sur ce PC.
- **Remplacés par Quickshell :** waybar, mako, dunst, swaybg, autotiling, slurp, nm-applet, blueman,
  nwg-drawer, wmenu, hyprlock. Mako est même gênant : D-Bus peut le lancer avant Quickshell, et il
  prend alors les notifications.
- **greetd et tuigreet** sont installés sur le T490 mais ne servent pas.

## 3. Déployer la config

oh-my-zsh d'abord, car `install.sh` y lie le thème du prompt :

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended --keep-zshrc
mkdir -p ~/Development && cd ~/Development
[ -d SwayFxDotfiles ] || git clone https://github.com/Anthoxoo/SwayFxDotfiles
cd SwayFxDotfiles && git pull --ff-only
./install.sh --dry-run      # montre le résumé à l'utilisateur
./install.sh
chsh -s /usr/bin/zsh        # CachyOS utilise souvent fish ; demande le mot de passe
```

- `install.sh` copie les configs et sauvegarde chaque fichier remplacé dans
  `~/.local/state/dotfiles-backup/<date>/`. Au premier passage, il applique le thème `orange-black`.
- Il a été testé sur le T490 dans un dossier personnel vide : il se termine sans erreur et la config
  sway obtenue est valide.
- Il faut oh-my-zsh dans `~/.oh-my-zsh`. Le paquet `cachyos-zsh-config` l'installe ailleurs
  (`/usr/share/oh-my-zsh`) et ne suffit pas.
- **Compare l'ancien `.zshrc`** (dans la sauvegarde) avec le nouveau, et propose de remettre ce qui
  sert encore.
- **Effet sur GNOME :** le thème modifie les réglages GTK communs (icônes, accent, mode sombre). La
  session GNOME change donc aussi d'apparence. C'est normal.

## 4. Adapter au matériel, avant d'ouvrir la session

Modifie `~/.config/...`, puis recopie dans le dépôt.

- **Écran interne, `sway/config.d/output`.** Le T490 impose `eDP-1` en 1920x1080, et ce ThinkPad a
  sans doute aussi un `eDP-1`.
  - Dalle 1920x1080 : rien à faire.
  - Autre définition : identifie les écrans par leur nom complet, « marque modèle série », que donne
    `swaymsg -t get_outputs` dans la session. Retire `resolution 1920x1080` de la ligne `eDP-1` :
    sway prend alors le mode natif, qui est bien 1920x1080 sur le T490. Ajoute ensuite une ligne avec
    `scale` pour la nouvelle dalle.
  - `HDMI-A-2` est placé à `1920 0`, pour un écran interne large de 1920. Adapte si la largeur
    (définition divisée par `scale`) est différente.
  - Quickshell n'a été utilisé qu'à l'échelle 1 : avec un autre `scale`, vérifie la barre, les menus
    et l'outil de capture.
- **Touchpad, `sway/config.d/input`.** Le bloc `type:touchpad` est en commentaire. Le décommenter
  l'active aussi sur le T490 : si l'utilisateur le veut ici seulement, vise l'identifiant exact du
  touchpad (`swaymsg -t get_inputs`).
- **Clavier.** La config impose `fr`.
- **Décodage vidéo.** GPU Intel : `intel-media-driver` et `libva-utils`, puis teste `vainfo`.
  `LIBVA_DRIVER_NAME=iHD` n'est défini que pour `T490` dans `.zshrc` ; n'ajoute ce hostname que si
  `vainfo` échoue sans.
- **Nom d'utilisateur.** S'il n'est pas `antoine`, corrige les chemins de `gtk-3.0/bookmarks`.

## 5. Première session SwayFX, depuis GDM

1. Vérifie la config : `sway -C -c ~/.config/sway/config`.
2. **Ne lance pas sway dans une fenêtre de GNOME** : ses commandes de démarrage changeraient
   l'environnement de la session en cours.
3. Préviens l'utilisateur : la fermeture de sa session t'arrêtera. Note où tu en es, puis il te relance
   avec `claude --continue` depuis le même dossier.
4. Il se déconnecte, choisit **Sway** dans la roue dentée de GDM, puis se connecte.
5. En cas de problème : `Super+Échap` (menu d'alimentation) pour se déconnecter, ou `Ctrl+Alt+F3`,
   puis retour sur GNOME. Les journaux sont
   `/tmp/quickshell.log` et `qs log`.

À tester avec lui :

| Raccourci | Effet |
|---|---|
| `Super+Entrée`, `Super+D`, `Super+E` | terminal, launcher, fichiers |
| `Super+B`, `Super+V`, `Super+S` | navigateur, Zed, Obsidian |
| `Super+Shift+W/B/V/M` | menus wifi, bluetooth, audio, écrans |
| `Super+Shift+T`, `Super+Ctrl+W` | thèmes, fonds d'écran |
| `Super+L`, `Super+Échap` | verrouillage, menu d'alimentation |
| `Impr` | capture d'écran |

Laisse l'utilisateur choisir son thème. Teste le verrouillage **pendant qu'il est devant le PC**.

## 6. Écran de connexion : passer de GDM à SDDM

À faire seulement quand l'étape 5 est validée et que l'utilisateur est d'accord. Il exécute :

```sh
cd ~/Development/SwayFxDotfiles
sudo cp -r sddm-theme /usr/share/sddm/themes/omarchy
sudo mkdir -p /etc/sddm.conf.d
printf '[General]\nInputMethod=\n\n[Theme]\nCurrent=omarchy\n' | sudo tee /etc/sddm.conf.d/theme.conf
localectl status                       # « X11 Layout » doit être fr
sudo systemctl disable gdm && sudo systemctl enable sddm
```

- **Si « X11 Layout » n'est pas `fr`** : `sudo localectl set-x11-keymap fr`. Sans cela, SDDM passe en
  qwerty et le mot de passe est refusé.
- Essai du thème sans redémarrer :
  `sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/omarchy`.
- Retour arrière depuis `Ctrl+Alt+F3` : `sudo systemctl disable sddm && sudo systemctl enable gdm`,
  puis redémarrer.

## 7. Configurer les applications

- **Firefox.** Lance-le une fois, ferme-le, puis exécute `~/.config/themes/firefox-setup.sh`. Au
  redémarrage, active « Theme Sync » dans `about:addons` : l'extension arrive désactivée. Elle est
  signée, donc ne touche pas à `xpinstall.signatures.required`.
  - Extensions du T490, que Firefox Sync peut rapporter : uBlock Origin, Dark Reader, Volume Control,
    CS2 Trader, CSFloat Market Checker, pp calculator.
- **Zen**, si l'utilisateur le préfère : `zen-browser-bin` (dépôt CachyOS) et le même script. Pas la
  version Flatpak, où la synchronisation du thème ne marche pas.
- **Obsidian.** L'utilisateur ouvre son coffre une fois, puis `~/.config/themes/theme apply` y installe
  le thème. Extensions utilisées : `obsidian-git` et `remember-cursor-position`.
- **Zed** s'appelle `zeditor` sur Arch, ce que `Super+V` gère. Le thème « Theme » suit le thème global.
  Installe l'extension `charmed-icons` pour les icônes, puis les langages voulus : html, java, sql,
  svelte, toml, ini, git-firefly.
- **Neovim.** Au premier lancement, LazyVim télécharge ses extensions.
- **Tailscale.** `sudo systemctl enable --now tailscaled`, puis `sudo tailscale up` (connexion par
  l'utilisateur) et `sudo tailscale set --operator=$USER` pour le bouton de la barre.
- **GitHub.** L'utilisateur lance `gh auth login`, puis `gh auth setup-git`. Règle aussi son nom et son
  e-mail git avec lui. Ses projets vont dans `~/Development`.
- **LocalSend et le pare-feu.** CachyOS peut avoir `ufw` actif. Si l'appareil n'est pas vu :
  `sudo ufw allow 53317 comment LocalSend`, avec l'accord de l'utilisateur.
- **Wifi.** GNOME peut garder un mot de passe dans son trousseau, hors de portée de Quickshell. Si un
  réseau connu ne se connecte plus, resaisis son mot de passe dans le menu wifi.

## 8. Ce que l'utilisateur copie lui-même depuis le T490

Avec LocalSend ou une clé USB. Rien de tout cela ne va dans le dépôt.

- **Agenda :** `~/.config/quickshell/ical.conf`, puis `chmod 600`. Google Tasks n'est pas configuré sur
  le T490 : il n'y a rien d'autre à copier pour l'agenda.
- **Documents**, dont le coffre Obsidian `~/Documents/Vault`. Copie le dossier entier : seul son
  sous-dossier `vault/` est un dépôt git, et il a un commit et des notes pas encore poussés.
- **Images et musique.**
- **brisage**, application fermée : `~/.config/dofus-brisage/` et `~/.local/share/dofus-brisage/` (prix
  et coefficients saisis à la main).
- **Projets.** Tous les dépôts du T490 ont un remote et aucun commit en attente. Quatre ont des
  fichiers non commités, que l'utilisateur doit regarder avant de quitter l'ancien PC.

## 9. AirPods (si l'utilisateur les utilise ici)

```sh
sudo pacman -S --needed cmake ninja qt6-base qt6-connectivity qt6-declarative qt6-tools libpulse pkgconf
~/Development/SwayFxDotfiles/librepods/install.sh
```

Le script applique un correctif (un scan Bluetooth de 10 s toutes les 5 min, au lieu d'un scan continu
qui charge le processeur) et lance le service en `--headless`. Garde les deux. N'attache jamais `gdb` à
librepods : il se fige. Détails dans `librepods/README.md`.

## 10. Vérification finale

- [ ] La barre s'affiche et les notifications viennent de Quickshell (`pgrep -a mako` ne renvoie rien).
- [ ] L'écran est net, à la bonne définition et à la bonne échelle.
- [ ] Verrouillage, déverrouillage et mise en veille (capot fermé) fonctionnent.
- [ ] Wifi, bluetooth, son, luminosité, batterie et profils d'énergie répondent dans les menus.
- [ ] Un changement de thème recolore barre, fenêtres, GTK, terminal, Neovim, btop, Zed, Firefox et
      Obsidian. Le thème choisi par l'utilisateur est remis ensuite.
- [ ] `pkexec true` ouvre la fenêtre d'authentification de Quickshell.
- [ ] Le partage d'écran marche dans Firefox et Vesktop.
- [ ] SDDM accepte le mot de passe, en azerty.
- [ ] Les réglages propres à ce PC sont dans le dépôt, sans secret, et le README cite la machine.
- [ ] `HANDOFF-thinkpad.md` est supprimé du dépôt, avec l'accord de l'utilisateur.

Ne propose de retirer GNOME qu'après plusieurs jours sans problème. `gnome-keyring` et `nautilus`
doivent rester.

## Pièges connus

- **`swaymsg reload`** (`Super+Shift+C`) relance aussi Quickshell. C'est voulu.
- **Relancer Quickshell :** `swaymsg -q exec ~/.config/quickshell/scripts/start-quickshell.sh`. Le
  script tue tout processus dont la ligne de commande contient son nom : lance-le seul, pas au milieu
  d'une longue commande shell.
- **`QSG_TRANSIENT_IMAGES`** ne doit jamais être défini : les icônes deviennent des carrés unis.
- **Écran verrouillé sans formulaire :** `Ctrl+Alt+F3`, se connecter, puis
  `WAYLAND_DISPLAY=wayland-1 swaylock`.
- **Do Not Disturb** n'a plus de raccourci : `Super+Shift+N` lance brisage. La commande reste
  `~/.config/quickshell/scripts/notif-ctl.sh toggle-dnd`.
