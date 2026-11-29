#!/usr/bin/env bash
set -e

export DEBIAN_FRONTEND=noninteractive
SUDO="sudo -E env DEBIAN_FRONTEND=noninteractive"

# 1. Install desktop + VNC tools
if ! command -v vncserver >/dev/null 2>&1 || ! command -v websockify >/dev/null 2>&1; then
  $SUDO apt-get -o Acquire::ForceIPv4=true update -qq
  $SUDO apt-get -o Acquire::ForceIPv4=true install -y xfce4 xfce4-goodies tightvncserver novnc websockify
fi

# 2. Install Firefox (portable) if missing
if [ ! -x /usr/local/bin/firefox ]; then
  curl -L -o /tmp/firefox.tar.xz "https://download.mozilla.org/?product=firefox-latest&os=linux64&lang=en-US"
  mkdir -p /home/vscode/firefox
  tar -xf /tmp/firefox.tar.xz -C /home/vscode/firefox --strip-components=1
  $SUDO ln -sf /home/vscode/firefox/firefox /usr/local/bin/firefox
fi

# 3. VNC password (non-interactive)
mkdir -p "$HOME/.vnc"
if [ ! -f "$HOME/.vnc/passwd" ]; then
  printf 'desktop' | vncpasswd -f > "$HOME/.vnc/passwd"
fi

# 4. XFCE startup
cat > "$HOME/.vnc/xstartup" <<'EOF'
#!/bin/bash
xrdb "$HOME/.Xresources"
startxfce4 &
EOF
chmod +x "$HOME/.vnc/xstartup"

# 5. Restart VNC cleanly
pkill -f Xtightvnc >/dev/null 2>&1 || true
pkill -f websockify >/dev/null 2>&1 || true
sleep 1
vncserver -kill :1 >/dev/null 2>&1 || true
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
vncserver :1 -geometry 1366x768 -depth 24

# 6. Start noVNC web proxy detached (survives terminal close)
setsid nohup websockify --web=/usr/share/novnc/ 6080 127.0.0.1:5901 >/tmp/novnc.log 2>&1 < /dev/null &

# 7. Firefox desktop shortcut
mkdir -p "$HOME/Desktop"
cat > "$HOME/Desktop/firefox.desktop" <<'EOF'
[Desktop Entry]
Version=1.0
Type=Application
Name=Firefox
Comment=Web Browser
Exec=/usr/local/bin/firefox
Icon=/home/vscode/firefox/browser/chrome/icons/default/default128.png
Terminal=false
Categories=Network;WebBrowser;
EOF
chmod +x "$HOME/Desktop/firefox.desktop"

echo "DESKTOP READY. Open https://<YOUR-CODESPACE>-6080.app.github.dev/vnc.html"
echo "VNC password: desktop"
