#!/usr/bin/env bash
set -e

# 1. Install GUI + VNC tools (only if missing)
if ! command -v vncserver >/dev/null 2>&1 || ! command -v websockify >/dev/null 2>&1; then
  sudo apt-get update
  sudo apt-get install -y xfce4 xfce4-goodies tightvncserver novnc websockify
fi

# 2. Set VNC password (default: desktop)
mkdir -p "$HOME/.vnc"
if [ ! -f "$HOME/.vnc/passwd" ]; then
  printf 'desktop\ndesktop\nn\n' | vncpasswd
fi

# 3. XFCE startup script
cat > "$HOME/.vnc/xstartup" <<'EOF'
#!/bin/bash
xrdb "$HOME/.Xresources"
startxfce4 &
EOF
chmod +x "$HOME/.vnc/xstartup"

# 4. Start Xvnc on display :1 (VNC port 5901)
if ! pgrep -f "Xvnc :1" >/dev/null 2>&1; then
  vncserver -kill :1 >/dev/null 2>&1 || true
  rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
  vncserver :1 -geometry 1366x768 -depth 24
fi

# 5. Start noVNC web proxy on port 6080
if ! pgrep -f "websockify.*6080" >/dev/null 2>&1; then
  nohup websockify --web=/usr/share/novnc/ 6080 127.0.0.1:5901 >/tmp/novnc.log 2>&1 &
fi

echo "======================================================================"
echo "Desktop is starting."
echo "Open this URL in your browser (set port 6080 visibility to Public first):"
echo "https://<YOUR-CODESPACE>-6080.app.github.dev/vnc.html?host=127.0.0.1&port=5901"
echo "VNC password: desktop"
echo "======================================================================"
