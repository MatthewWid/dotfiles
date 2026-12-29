#!/bin/bash
# Sets up Guitar Pro 8 under Wine in a dedicated prefix: silently installs it
# from the official installer, adds fonts, then creates the launcher, desktop
# entry, icon and file associations. Safe to re-run; the installer step is
# skipped when Guitar Pro is already installed.
set -euo pipefail

PREFIX="$HOME/.local/share/wineprefixes/guitar-pro-8"
INSTALLER="$HOME/Downloads/guitar-pro-8.1.5-setup.exe"
EXE="$PREFIX/drive_c/Program Files/Arobas Music/Guitar Pro 8/GuitarPro.exe"
LAUNCHER="$HOME/.local/bin/guitar-pro-8"
DESKTOP="$HOME/.local/share/applications/guitar-pro-8.desktop"
ICON="$HOME/.local/share/icons/hicolor/256x256/apps/guitar-pro-8.png"

export WINEPREFIX="$PREFIX" WINEDEBUG="${WINEDEBUG:--all}"

# --- Install -----------------------------------------------------------------
if [ ! -f "$EXE" ]; then
	mkdir -p "$(dirname "$INSTALLER")"
	if [ ! -f "$INSTALLER" ]; then
		echo "  Downloading the Guitar Pro 8 installer (~1 GB)..."
		url=$(curl -sL 'https://www.guitar-pro.com/download-guitar-pro?download=direct' \
			| grep -oE 'https://download\.assets-arobas-music\.com[^"'"'"'<> ]*\.exe[^"'"'"'<> ]*' \
			| head -1 | sed 's/&amp;/\&/g')
		[ -n "$url" ] || { echo "  !! Could not find the Guitar Pro installer download link." >&2; exit 1; }
		curl -fL --retry 3 -o "$INSTALLER" "$url"
	fi

	echo "  Creating Wine prefix and installing fonts..."
	wineboot -i
	winetricks -q corefonts
	# Guitar Pro's UI expects Segoe UI; Wine would otherwise substitute
	# Times New Roman. Wine picks up any font dropped in windows/Fonts.
	mkdir -p "$PREFIX/drive_c/windows/Fonts"
	for font in segoeui.ttf segoeuib.ttf segoeuii.ttf segoeuiz.ttf segoeuil.ttf \
		seguili.ttf segoeuisl.ttf seguisli.ttf seguisb.ttf seguisbi.ttf \
		seguibl.ttf seguibli.ttf; do
		curl -fsSL -o "$PREFIX/drive_c/windows/Fonts/$font" \
			"https://raw.githubusercontent.com/mrbvrz/segoe-ui-linux/a89213b7136da6dd5c3638db1f2c6e814c40fa84/font/$font" \
			|| echo "  !! Could not download $font, continuing..." >&2
	done

	echo "  Installing Guitar Pro 8 (takes a few minutes)..."
	wine "$INSTALLER" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
	wineserver -w
	[ -f "$EXE" ] || { echo "  !! Guitar Pro 8 installation failed." >&2; exit 1; }
else
	echo "  Guitar Pro 8 is already installed in $PREFIX - skipping install."
fi

# --- Launcher, desktop entry, icon -------------------------------------------
mkdir -p "$(dirname "$LAUNCHER")" "$(dirname "$DESKTOP")" "$(dirname "$ICON")"

cat > "$LAUNCHER" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
export WINEPREFIX="$HOME/.local/share/wineprefixes/guitar-pro-8"
export WINEDEBUG="${WINEDEBUG:--all}"
exe='C:\Program Files\Arobas Music\Guitar Pro 8\GuitarPro.exe'
if [ "$#" -eq 0 ]; then
	exec wine "$exe"
fi
args=()
for arg in "$@"; do
	if [ -e "$arg" ]; then
		args+=("$(winepath -w "$arg")")
	else
		args+=("$arg")
	fi
done
exec wine "$exe" "${args[@]}"
EOF
chmod +x "$LAUNCHER"

# Icon comes from the installed exe; icoutils is installed alongside Wine.
if command -v wrestool >/dev/null 2>&1 && command -v icotool >/dev/null 2>&1; then
	tmp=$(mktemp -d)
	if wrestool -x -t 14 "$EXE" -o "$tmp/app.ico" 2>/dev/null \
		&& icotool -x -o "$tmp" "$tmp/app.ico" 2>/dev/null; then
		cp "$tmp"/*_256x256x32.png "$ICON"
	fi
	rm -rf "$tmp"
else
	echo "  !! icoutils is missing (wrestool/icotool) - skipping icon extraction." >&2
fi

cat > "$DESKTOP" <<EOF
[Desktop Entry]
Type=Application
Name=Guitar Pro 8
Comment=Guitar tablature editor (Wine)
Exec=$LAUNCHER %F
Icon=$ICON
Terminal=false
Categories=AudioVideo;Audio;Music;
StartupWMClass=guitarpro.exe
MimeType=application/x-guitar-pro;
EOF

mkdir -p "$HOME/.local/share/mime/packages"
cat > "$HOME/.local/share/mime/packages/guitar-pro.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<mime-info xmlns="http://www.freedesktop.org/standards/shared-mime-info">
  <mime-type type="application/x-guitar-pro">
    <comment>Guitar Pro tablature</comment>
    <glob pattern="*.gp" weight="80"/>
    <glob pattern="*.gp3" weight="80"/>
    <glob pattern="*.gp4" weight="80"/>
    <glob pattern="*.gp5" weight="80"/>
    <glob pattern="*.gpx" weight="80"/>
    <glob pattern="*.gtp" weight="80"/>
  </mime-type>
</mime-info>
EOF

update-mime-database "$HOME/.local/share/mime" >/dev/null 2>&1 || true
update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
xdg-mime default guitar-pro-8.desktop application/x-guitar-pro 2>/dev/null || true
command -v kbuildsycoca6 >/dev/null 2>&1 && kbuildsycoca6 --noincremental >/dev/null 2>&1 || true

# Drop the duplicate launcher Wine's winemenubuilder creates for the Start Menu link.
rm -f "$HOME/.local/share/applications/wine/Programs/Arobas Music/Guitar Pro 8/Guitar Pro 8.desktop"
rm -f "$PREFIX/drive_c/ProgramData/Microsoft/Windows/Start Menu/Programs/Arobas Music/Guitar Pro 8/Guitar Pro 8.lnk"

echo "  Guitar Pro 8 is ready - launch it from your app menu and enter your license key."
