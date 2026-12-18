#!/bin/bash
# Playpex for Plasma Bigscreen: installs Playpex TV system-wide, the Playpex
# look (colours, fonts, wallpaper, splash) and pins Playpex TV first in the
# TV user's favourites.
#
#   sudo ./install.sh            the TV user is "tv"
#   sudo ./install.sh <user>     another TV user
#
# Log that user out of Bigscreen first: Plasma rewrites its config on exit.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
TV_USER="${1:-tv}"
OWNER="${SUDO_USER:-iheb}"
OWNER_HOME="$(getent passwd "$OWNER" | cut -d: -f6)"
APPIMAGE_SRC="$OWNER_HOME/.local/opt/playpex-tv/Playpex-TV.AppImage"

[ "$(id -u)" = 0 ] || { echo "Run it with sudo: sudo $0 $*"; exit 1; }
TV_HOME="$(getent passwd "$TV_USER" | cut -d: -f6)" || { echo "No user '$TV_USER'"; exit 1; }
if pgrep -u "$TV_USER" -x plasmashell >/dev/null; then
    echo "Bigscreen is running as '$TV_USER': log out of it first (its power menu, or"
    echo "  sudo loginctl terminate-user $TV_USER), then run this again."
    exit 1
fi
[ -f "$APPIMAGE_SRC" ] || { echo "Playpex TV not found at $APPIMAGE_SRC"; exit 1; }

step() { printf '\n==> %s\n' "$*"; }

# what the home needs beyond Plasma Bigscreen (the server link, sounds, effects)
missing=""
for pkg in qt6-websockets qt6-multimedia qt6-5compat; do
    pacman -Q "$pkg" >/dev/null 2>&1 || missing="$missing $pkg"
done
[ -z "$missing" ] || { echo "Install these first: sudo pacman -S$missing"; exit 1; }

step "Playpex TV, for every user (unpacked: no AppImage mount, no AppImageLauncher prompt)"
TMP="$(mktemp -d)"
(cd "$TMP" && APPIMAGELAUNCHER_DISABLE=1 "$APPIMAGE_SRC" --appimage-extract >/dev/null)
rm -rf /opt/playpex-tv
install -d /opt/playpex-tv
mv "$TMP/squashfs-root" /opt/playpex-tv/app
rm -rf "$TMP"
chmod -R a+rX /opt/playpex-tv
# leftovers of AppImageLauncher integrating the AppImage under the TV user
rm -f "$TV_HOME"/Applications/Playpex-TV*.AppImage
rm -f "$TV_HOME"/.local/share/applications/appimagekit_*Playpex_TV*.desktop
find "$TV_HOME/.local/share/icons" -name 'appimagekit_*playpex-tv*' -delete 2>/dev/null || true
install -Dm644 "$HERE/icons/playpex-tv.svg" /usr/share/icons/hicolor/scalable/apps/playpex-tv.svg
install -Dm644 "$HERE/icons/playpex-tv-512.png" /usr/share/icons/hicolor/512x512/apps/playpex-tv.png
cat > /usr/share/applications/playpex-tv.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Media Manager
GenericName=Films and shows
Comment=Your library. Every screen.
Exec=/opt/playpex-tv/app/playpex-tv --no-sandbox %U
TryExec=/opt/playpex-tv/app/playpex-tv
Icon=playpex-tv
Terminal=false
StartupNotify=true
StartupWMClass=playpex-tv
Categories=AudioVideo;Video;Player;TV;
Keywords=movies;series;streaming;tv;media;
MimeType=x-scheme-handler/playpex;
EOF
gtk-update-icon-cache -qf /usr/share/icons/hicolor || true
update-desktop-database -q /usr/share/applications || true

step "Playpex's player (playpex-player: libmpv under Media Manager's player page)"
PLAYER_SRC="$HERE/../apps/player/build/playpex-player"
if [ -x "$PLAYER_SRC" ]; then
    install -Dm755 "$PLAYER_SRC" /usr/local/bin/playpex-player
    cat > /usr/share/applications/playpex-player.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Playpex player
Comment=Films and shows, played by Media Manager
Exec=/usr/local/bin/playpex-player
Icon=playpex-tv
NoDisplay=true
StartupWMClass=playpex-player
EOF
    echo "  Media Manager plays through it"
else
    echo "  not built (npm run console:build): Media Manager keeps its own player"
fi

step "Playpex.Gamepad (the on-screen keyboard's Y, L3 and R3)"
GAMEPAD_SRC="$HERE/gamepad/build/Playpex/Gamepad"
if [ -f "$GAMEPAD_SRC/qmldir" ]; then
    rm -rf /usr/lib/qt6/qml/Playpex/Gamepad
    install -d /usr/lib/qt6/qml/Playpex/Gamepad
    cp "$GAMEPAD_SRC"/qmldir "$GAMEPAD_SRC"/*.so "$GAMEPAD_SRC"/*.qmltypes /usr/lib/qt6/qml/Playpex/Gamepad/
    echo "  Y types a space, L3 changes page, R3 picks a suggestion"
else
    echo "  not built (npm run console:build): the keyboard's on-screen keys do it all"
fi

step "The console's keyboard in every app (playpex-keyboard, KWin's input method)"
IME_BIN="$HERE/ime/build/playpex-keyboard"
if [ -x "$IME_BIN" ]; then
    install -Dm755 "$IME_BIN" /usr/local/bin/playpex-keyboard
    install -Dm644 "$HERE/ime/playpex-keyboard.desktop" /usr/share/applications/playpex-keyboard.desktop
    # its window, beside the home's own keyboard and theme (the same files)
    IME_QML=/usr/share/playpex-console/ime
    rm -rf "$IME_QML"
    install -d "$IME_QML/ime"
    install -m644 "$HERE/ime/qml/main.qml" "$IME_QML/ime/main.qml"
    cp -r "$HERE/homescreen/org.kde.bigscreen.homescreen/contents/ui/keyboard" "$IME_QML/keyboard"
    cp -r "$HERE/homescreen/org.kde.bigscreen.homescreen/contents/ui/theme" "$IME_QML/theme"
    chmod -R a+rX "$IME_QML"
    "$HERE/ime/setup-tv-keyboard" "$TV_HOME"
    chown "$TV_USER:$TV_USER" "$TV_HOME/.config/kwinrc" "$TV_HOME/.config/chrome-flags.conf"
    echo "  any app's text field opens the keyboard (Chrome too); log the TV user in again"
else
    echo "  not built (npm run console:build): apps' text fields get no keyboard"
fi

step "YouTube (VacuumTube, YouTube's TV app; unpacked like Playpex TV)"
VT_SRC="$OWNER_HOME/.local/opt/vacuumtube/VacuumTube.AppImage"
if [ -f "$VT_SRC" ]; then
    TMP="$(mktemp -d)"
    (cd "$TMP" && APPIMAGELAUNCHER_DISABLE=1 "$VT_SRC" --appimage-extract >/dev/null)
    rm -rf /opt/vacuumtube
    install -d /opt/vacuumtube
    mv "$TMP/squashfs-root" /opt/vacuumtube/app
    rm -rf "$TMP"
    chmod -R a+rX /opt/vacuumtube
    rm -f "$TV_HOME"/.local/share/applications/appimagekit_*VacuumTube*.desktop
    install -Dm644 "$HERE/icons/playpex-youtube.svg" /usr/share/icons/hicolor/scalable/apps/playpex-youtube.svg
    cat > /usr/share/applications/vacuumtube.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=YouTube
Comment=YouTube on the TV
Exec=/opt/vacuumtube/app/vacuumtube --no-sandbox %U
TryExec=/opt/vacuumtube/app/vacuumtube
Icon=playpex-youtube
Terminal=false
StartupNotify=true
StartupWMClass=rocks.shy.VacuumTube
Categories=AudioVideo;
Keywords=YouTube;YT;VacuumTube;
EOF
    gtk-update-icon-cache -qf /usr/share/icons/hicolor || true
    update-desktop-database -q /usr/share/applications || true
else
    echo "  skipped: no $VT_SRC (VacuumTube's AppImage)"
fi

step "The start-bigscreen command"
install -Dm755 "$HERE/start-bigscreen" /usr/local/bin/start-bigscreen

step "Fonts (Netflix Sans, Futura Lt BT)"
install -d /usr/local/share/fonts/playpex
install -m644 "$HERE"/fonts/*.ttf /usr/local/share/fonts/playpex/
fc-cache -f /usr/local/share/fonts/playpex >/dev/null

step "Colour scheme, wallpaper, global theme"
install -Dm644 "$HERE/color-schemes/Playpex.colors" /usr/share/color-schemes/Playpex.colors
rm -f /usr/share/wallpapers/Playpex/contents/images/1920x1080.jpg
install -Dm644 "$HERE/wallpaper/3840x2160.jpg" /usr/share/wallpapers/Playpex/contents/images/3840x2160.jpg
cat > /usr/share/wallpapers/Playpex/metadata.json <<'EOF'
{ "KPlugin": { "Id": "Playpex", "Name": "Playpex", "License": "Proprietary", "Authors": [{ "Name": "Playpex" }] } }
EOF
rm -rf /usr/share/plasma/look-and-feel/tv.playpex.bigscreen
cp -r "$HERE/look-and-feel/tv.playpex.bigscreen" /usr/share/plasma/look-and-feel/
chmod -R a+rX /usr/share/plasma/look-and-feel/tv.playpex.bigscreen /usr/share/wallpapers/Playpex

step "Settings of '$TV_USER'"
cd /   # the TV user can't read this folder
as_tv() { runuser -u "$TV_USER" -- env HOME="$TV_HOME" XDG_CONFIG_HOME="$TV_HOME/.config" QT_QPA_PLATFORM=offscreen "$@"; }
kw() { as_tv kwriteconfig6 "$@"; }

# the colour scheme's groups copied into kdeglobals (what Plasma's own apply does)
as_tv dbus-run-session plasma-apply-colorscheme Playpex >/dev/null 2>&1 || true
kw --file kdeglobals --group General --key ColorScheme Playpex
kw --file kdeglobals --group KDE --key LookAndFeelPackage tv.playpex.bigscreen
kw --file kdeglobals --group Icons --key Theme breeze-dark

FONT="Netflix Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
kw --file kdeglobals --group General --key font "$FONT"
kw --file kdeglobals --group General --key menuFont "$FONT"
kw --file kdeglobals --group General --key toolBarFont "$FONT"
kw --file kdeglobals --group General --key smallestReadableFont "Netflix Sans,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
kw --file kdeglobals --group WM --key activeFont "Netflix Sans,10,-1,5,500,0,0,0,0,0,0,0,0,0,0,1"
# the volume's level is the console's own (the home's notifications, ui/notify/):
# Plasma's pop-ups for the volume, muting and the output go
kw --file plasmaparc --group General --key VolumeOsd false
kw --file plasmaparc --group General --key MuteOsd false
kw --file plasmaparc --group General --key DefaultOutputDeviceOsd false

kw --file ksplashrc --group KSplash --key Engine KSplashQML
kw --file ksplashrc --group KSplash --key Theme tv.playpex.bigscreen

# the wallpaper, set once inside the session (Plasma owns that file while it runs)
install -d -o "$TV_USER" -g "$TV_USER" "$TV_HOME/.config/autostart"
cat > "$TV_HOME/.config/autostart/playpex-wallpaper.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Playpex wallpaper (once)
Exec=sh -c 'sleep 3; plasma-apply-wallpaperimage /usr/share/wallpapers/Playpex/contents/images/3840x2160.jpg && rm -f "$HOME/.config/autostart/playpex-wallpaper.desktop"'
X-KDE-autostart-phase=2
NoDisplay=true
EOF
chown "$TV_USER:$TV_USER" "$TV_HOME/.config/autostart/playpex-wallpaper.desktop"

step "TV size: 150 % on the first login, games at full resolution"
install -m755 "$HERE/display/tv-scale" /usr/local/bin/tv-scale
cat > "$TV_HOME/.config/autostart/playpex-tv-scale.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=TV size (once)
Exec=/usr/local/bin/tv-scale
X-KDE-autostart-phase=1
NoDisplay=true
EOF
chown "$TV_USER:$TV_USER" "$TV_HOME/.config/autostart/playpex-tv-scale.desktop"
# X11 apps (Proton games) draw at the screen's real resolution instead of
# being upscaled (blurred) by KWin
kw --file kwinrc --group Xwayland --key XwaylandClientsScale true

step "Navigation sounds"
install -d -o "$TV_USER" -g "$TV_USER" "$TV_HOME/.local" "$TV_HOME/.local/share" "$TV_HOME/.local/share/sounds" "$TV_HOME/.local/share/sounds/plasma-bigscreen"
install -m644 -o "$TV_USER" -g "$TV_USER" "$HERE"/sounds/moving.wav "$HERE"/sounds/clicked.wav "$TV_HOME/.local/share/sounds/plasma-bigscreen/"
# Bigscreen keeps them off unless asked (Settings → navigation sounds); the
# home and the Home overlay play theirs only when it is on
kw --file plasmabigscreenrc --group General --key navigationSoundEnabled --type bool true
step "Playpex Console mode for Playpex TV (this session only)"
# Playpex TV started in the TV session opens on the console's profile (its
# own picker and splash are the console's); the desktop's Playpex TV is untouched
install -d -o "$TV_USER" -g "$TV_USER" "$TV_HOME/.config/plasma-workspace" "$TV_HOME/.config/plasma-workspace/env"
echo 'export PLAYPEX_CONSOLE=1' > "$TV_HOME/.config/plasma-workspace/env/playpex-console.sh"
chown "$TV_USER:$TV_USER" "$TV_HOME/.config/plasma-workspace/env/playpex-console.sh"

step "Console-style home screen"
# the TV user's own copy of Bigscreen's home (Plasma loads it before /usr/share's);
# delete that folder to get KDE's home back
HOME_PKG="$TV_HOME/.local/share/plasma/plasmoids/org.kde.bigscreen.homescreen"
install -d -o "$TV_USER" -g "$TV_USER" "$TV_HOME/.local/share/plasma" "$TV_HOME/.local/share/plasma/plasmoids"
rm -rf "$HOME_PKG"
cp -r "$HERE/homescreen/org.kde.bigscreen.homescreen" "$HOME_PKG"
chown -R "$TV_USER:$TV_USER" "$HOME_PKG"
rm -rf "$TV_HOME/.cache/plasmashell/qmlcache"

step "Notifications: the console's own, at the top right (no other daemon's)"
# other desktops' notification daemons (swaync, dunst, mako) would take the
# name first; for $TV_USER it waits for the home (shell/notify/claim-notifications.sh)
"$HERE/notify/claim-notifications.sh" "$TV_HOME"
chown -R "$TV_USER:$TV_USER" "$TV_HOME/.local/share/dbus-1" "$TV_HOME/.config/systemd"

step "Downloads: the Playpex server opens magnet links and .torrent files (for $TV_USER and $OWNER)"
install -m755 "$HERE/downloads/playpex-open-torrent" /usr/local/bin/playpex-open-torrent
install -m644 "$HERE/downloads/playpex-open-torrent.desktop" /usr/share/applications/playpex-open-torrent.desktop
update-desktop-database -q /usr/share/applications || true
for who in "$TV_USER" "$OWNER"; do
    home="$(getent passwd "$who" | cut -d: -f6)"
    runuser -u "$who" -- env HOME="$home" XDG_CONFIG_HOME="$home/.config" \
        xdg-mime default playpex-open-torrent.desktop x-scheme-handler/magnet application/x-bittorrent \
        && echo "  $who: magnets and .torrent files go to the Playpex server"
    # playpex: links (the console's Watch, "Open in Media Manager") open Playpex TV at a title
    runuser -u "$who" -- env HOME="$home" XDG_CONFIG_HOME="$home/.config" \
        xdg-mime default playpex-tv.desktop x-scheme-handler/playpex || true
done

step "Games (GE-Proton, $TV_USER's own prefixes, launchers)"
# The owner's games run in Steam through GE-Proton; $TV_USER runs them with the
# same GE-Proton (copied to /opt) and copies of the owner's prefixes (saves
# included, then separate), without Steam: games/play-game.
OWNER_STEAM="$OWNER_HOME/.local/share/Steam"
GE_NAME=GE-Proton11-12-x86_64
GE_OLD="$OWNER_STEAM/compatibilitytools.d/$GE_NAME"
GE_NEW="/opt/ge-proton/$GE_NAME"
if [ ! -x "$GE_NEW/proton" ]; then
    install -d /opt/ge-proton
    cp -a "$GE_OLD" "$GE_NEW.tmp" && mv "$GE_NEW.tmp" "$GE_NEW"
    chown -R root:root "$GE_NEW"
    chmod -R a+rX "$GE_NEW"
fi
install -m755 "$HERE/games/play-game" /usr/local/bin/play-game
# the games added on the console (Games › Add a game): their files, their art
install -m755 "$HERE/games/playpex-games" /usr/local/bin/playpex-games

step "Steam for $TV_USER, hidden (Paladins signs in through it: play-game paladins)"
# Steam runs without a window only while the game does: play-game starts it
# and closes it after (always on, it takes the controller's Home button, which
# then opens Steam instead of the Home overlay); it asks Steam to start the
# game from the owner's library (no second copy). /mnt/data is NTFS
# (ntfs3): every file is the owner's, ACLs there aren't enforced, and Wine
# won't use a prefix another user owns, so $TV_USER reads the game there and
# keeps its prefix at home (the wrapper below). Updates come from the owner's
# Steam on the desktop.
STEAM_LIB=/mnt/data/SteamLibrary
# no Steam from the session's start (an earlier install put it there)
rm -f "$TV_HOME/.config/autostart/steam-silent.desktop"
# the same GE-Proton the owner's Steam runs Paladins with, through a wrapper:
# Wine won't use the library's prefix (the owner's), so $TV_USER's own
# (games/steam-compat/proton: ~/.local/share/proton-prefixes/steam/<appid>)
TV_STEAM_TOOLS="$TV_HOME/.local/share/Steam/compatibilitytools.d"
TV_TOOL=Playpex-GE-Proton11-12
install -d -o "$TV_USER" -g "$TV_USER" "$TV_HOME/.local/share/Steam" "$TV_STEAM_TOOLS" "$TV_STEAM_TOOLS/$TV_TOOL"
install -m644 -o "$TV_USER" -g "$TV_USER" "$HERE"/games/steam-compat/*.vdf "$TV_STEAM_TOOLS/$TV_TOOL/"
install -m755 -o "$TV_USER" -g "$TV_USER" "$HERE/games/steam-compat/proton" "$TV_STEAM_TOOLS/$TV_TOOL/"
install -d -o "$TV_USER" -g "$TV_USER" "$TV_HOME/.local/share/proton-prefixes/steam"
# the library in its storage and Paladins on GE-Proton, without Steam's window
# (Steam is closed: $TV_USER is logged out)
install -m755 "$HERE/games/playpex-steam-setup" /usr/local/bin/playpex-steam-setup
if [ -d "$STEAM_LIB" ]; then
    as_tv /usr/local/bin/playpex-steam-setup "$STEAM_LIB" "444090=$TV_TOOL" \
        || echo "  Steam's storage not set up: run it again with $TV_USER logged out"
fi
echo "  once, on the TV: open Steam and sign in (Paladins then plays from the Games row)"

step "Themes (playpex-themes; the console's in the home, others in the system and the TV user's folders)"
install -m755 "$HERE/themes/playpex-themes" /usr/local/bin/playpex-themes
install -d /usr/local/share/playpex-console/themes
install -d -o "$TV_USER" -g "$TV_USER" "$TV_HOME/.local/share/playpex-console" "$TV_HOME/.local/share/playpex-console/themes"
# backdrops in depth: playpex-depth makes a depth map per picture (once, in the
# background, as art is added or first shown) with Depth Anything V2 Small
# (Apache-2.0, int8 ONNX) on ONNX Runtime. Without them the home shows its
# pictures flat; nothing else changes.
install -m755 "$HERE/depth/playpex-depth" /usr/local/bin/playpex-depth
DEPTH_MODEL=/usr/local/share/playpex-console/depth-anything-v2-small-int8.onnx
DEPTH_SHA=fcf51f1b230362b28690bb9d1809bf0431f29cad20534e3f589bd7285547f20d
if ! echo "$DEPTH_SHA  $DEPTH_MODEL" | sha256sum -c --status 2>/dev/null; then
    install -d /usr/local/share/playpex-console
    if curl -fsSL -o "$DEPTH_MODEL.part" \
            "https://huggingface.co/onnx-community/depth-anything-v2-small/resolve/main/onnx/model_quantized.onnx" \
        && echo "$DEPTH_SHA  $DEPTH_MODEL.part" | sha256sum -c --status; then
        mv "$DEPTH_MODEL.part" "$DEPTH_MODEL"
        chmod 644 "$DEPTH_MODEL"
    else
        rm -f "$DEPTH_MODEL.part"
        echo "  depth model: not downloaded (backdrops stay flat until the next install)"
    fi
fi
pacman -Q python-onnxruntime-cpu >/dev/null 2>&1 || pacman -Q python-onnxruntime >/dev/null 2>&1 \
    || echo "  backdrops in depth need ONNX Runtime: sudo pacman -S python-onnxruntime-cpu (then install again)"
# SteamGridDB's key (game covers, banners, logos) for this build only: from
# shell/local.env (git ignores it) or the caller's environment, into the TV
# user's session environment; never in the repository
[ -f "$HERE/local.env" ] && . "$HERE/local.env"
if [ -n "${PLAYPEX_STEAMGRIDDB_KEY:-}" ]; then
    install -d -o "$TV_USER" -g "$TV_USER" "$TV_HOME/.config/environment.d"
    printf 'PLAYPEX_STEAMGRIDDB_KEY=%s\n' "$PLAYPEX_STEAMGRIDDB_KEY" > "$TV_HOME/.config/environment.d/60-playpex.conf"
    chown "$TV_USER:$TV_USER" "$TV_HOME/.config/environment.d/60-playpex.conf"
    chmod 600 "$TV_HOME/.config/environment.d/60-playpex.conf"
    # and as a file playpex-games reads (the session's environment may be older)
    install -d -o "$TV_USER" -g "$TV_USER" "$TV_HOME/.config/playpex-console"
    printf '%s\n' "$PLAYPEX_STEAMGRIDDB_KEY" > "$TV_HOME/.config/playpex-console/build-steamgriddb-key"
    chown "$TV_USER:$TV_USER" "$TV_HOME/.config/playpex-console/build-steamgriddb-key"
    chmod 600 "$TV_HOME/.config/playpex-console/build-steamgriddb-key"
fi

PREFIXES="$TV_HOME/.local/share/proton-prefixes"
install -d -o "$TV_USER" -g "$TV_USER" "$PREFIXES"
# <slug> <Steam shortcut's compatdata id, or - for a prefix of its own> <game folder>
while read -r slug compat dir; do
    dest="$PREFIXES/$slug"
    if [ "$compat" = - ]; then
        install -d -o "$TV_USER" -g "$TV_USER" "$dest"
        echo "  $slug: a prefix of its own (made on the first start)"
    elif [ -d "$dest/pfx" ]; then
        echo "  $slug: prefix kept ($dest)"
    else
        echo "  $slug: copying the prefix (saves included)"
        cp -a "$OWNER_STEAM/steamapps/compatdata/$compat" "$dest"
        rm -f "$dest/pfx.lock"
        # its links into the owner's GE-Proton now point at /opt's
        find "$dest" -type l -lname "$GE_OLD/*" -print0 | while IFS= read -r -d '' link; do
            target="$(readlink "$link")"
            ln -sfn "$GE_NEW${target#"$GE_OLD"}" "$link"
        done
        sed -i "s|$GE_OLD|$GE_NEW|g; s|^$OWNER_STEAM\$|$TV_HOME/.local/share/proton-client|" "$dest/config_info"
        chown -R "$TV_USER:$TV_USER" "$dest"
    fi
    # the game writes into its own folder (logs, saves): $TV_USER may too
    if setfacl -R -m "u:$TV_USER:rwX" "$dir" \
        && find "$dir" -type d -exec setfacl -d -m "u:$TV_USER:rwX" {} +; then
        echo "  $slug: $TV_USER may write in $dir"
    else
        echo "  $slug: could not give $TV_USER write access to $dir"
    fi
done <<'GAMES'
god-of-war 2323259945 /mnt/data/Games/God of War
rdr2 3091634415 /mnt/data/Games/Red Dead Redemption 2
black-ops-2 - /mnt/data/Games/Call of Duty - Black Ops 2
gta-iv - /mnt/data/Games/Grand Theft Auto IV - The Complete Edition
GAMES

# Rocket League is an Epic game in the owner's Heroic: play-game runs it with
# Heroic's legendary and the owner's Heroic login (shared, not copied, so
# neither login goes stale), GE-Proton and Easy Anti-Cheat's Proton runtime.
HEROIC_CFG="$OWNER_HOME/.config/heroic"
LEGENDARY_CFG="$HEROIC_CFG/legendaryConfig/legendary"
RL_DIR=/mnt/data/Games/rocketleague
if [ -f "$LEGENDARY_CFG/user.json" ] && [ -d "$RL_DIR" ]; then
    # the runtime, readable by all (Heroic downloads it when the game's
    # Easy Anti-Cheat Runtime setting is on)
    rm -rf /opt/eac-runtime
    cp -a "$HEROIC_CFG/tools/runtimes/eac_runtime" /opt/eac-runtime
    chown -R root:root /opt/eac-runtime && chmod -R a+rX /opt/eac-runtime
    # the way to legendary's config, and the config itself (both users write it:
    # new files there stay writable by both)
    setfacl -m "u:$TV_USER:x" "$OWNER_HOME" "$OWNER_HOME/.config" "$HEROIC_CFG" "$HEROIC_CFG/legendaryConfig"
    setfacl -R -m "u:$TV_USER:rwX,u:$OWNER:rwX" "$LEGENDARY_CFG"
    find "$LEGENDARY_CFG" -type d -exec setfacl -d -m "u:$TV_USER:rwX,u:$OWNER:rwX" {} +
    echo "  rocket-league: $TV_USER uses $OWNER's Heroic login and /opt/eac-runtime"
    # the game updates itself through either user: both keep write access.
    # Defaults first: on ntfs3, setting a folder's default ACL drops its access
    # ACL entries, so these come after.
    if find "$RL_DIR" -type d -exec setfacl -d -m "u:$TV_USER:rwX,u:$OWNER:rwX" {} + \
        && setfacl -R -m "u:$TV_USER:rwX" "$RL_DIR" \
        && setfacl -m "u:$TV_USER:rwx" "$(dirname "$RL_DIR")"; then
        # (legendary only updates a game when it may write in its parent folder)
        echo "  rocket-league: $TV_USER may write in $RL_DIR"
    else
        echo "  rocket-league: could not give $TV_USER write access to $RL_DIR"
    fi
    install -d -o "$TV_USER" -g "$TV_USER" "$PREFIXES/rocket-league"
else
    echo "  rocket-league: skipped (no Heroic login at $LEGENDARY_CFG or no $RL_DIR)"
fi

# the games database (playpex-games, Games on the home): the first games, as
# if added by hand on the console (each once: edits, looks and removals on
# the console stay). play-game still starts them (their `launch`).
runuser -u "$TV_USER" -- env HOME="$TV_HOME" XDG_DATA_HOME="$TV_HOME/.local/share" \
    /usr/local/bin/playpex-games import "$HERE/games/defaults.json" "$HOME_PKG/contents/art"
# the launchers of before (the home lists the database's games now)
rm -f /usr/share/applications/playpex-game-*.desktop /usr/share/icons/hicolor/256x256/apps/playpex-game-*.png
gtk-update-icon-cache -qf /usr/share/icons/hicolor || true
update-desktop-database -q /usr/share/applications || true

step "Playpex TV and YouTube, first in the favourites"
install -d -o "$TV_USER" -g "$TV_USER" "$TV_HOME/.config"
PINS=(/usr/share/applications/playpex-tv.desktop)
[ -f /usr/share/applications/vacuumtube.desktop ] && PINS+=(/usr/share/applications/vacuumtube.desktop)
python3 -I "$HERE/pin-favourite.py" "$TV_HOME/.config/bigscreen-favs" "${PINS[@]}"
chown "$TV_USER:$TV_USER" "$TV_HOME/.config/bigscreen-favs"

step "Done"
echo "Log in as '$TV_USER' on tty2 (Ctrl+Alt+F2): the Playpex splash, colours and fonts,"
echo "Games: the games database (Add a game adds to it), Apps: Media Manager first."
