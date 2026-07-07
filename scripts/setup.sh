#!/bin/bash
# VPS Setup Script for Cloudflare Auto Signup
# Run as root on Ubuntu 22.04+ or Fedora

set -e

if command -v apt &> /dev/null; then
    PKG_UPDATE="apt update -y"
    PKG_INSTALL="apt install -y"
    CHROME_PKG="google-chrome-stable"
elif command -v dnf &> /dev/null; then
    PKG_UPDATE="dnf check-update || true"
    PKG_INSTALL="dnf install -y"
    CHROME_PKG="google-chrome-stable"
else
    echo "❌ Unsupported distro: need apt or dnf"
    exit 1
fi

PYTHON_BIN=${PYTHON_BIN:-python3}
PIP_BIN=${PIP_BIN:-$PYTHON_BIN -m pip}

echo "🔧 Setting up Cloudflare Auto Signup environment..."

# Update system
$PKG_UPDATE

# Install Chrome
if ! command -v google-chrome-stable &> /dev/null; then
    echo "📦 Installing Google Chrome..."
    if command -v apt &> /dev/null; then
        $PKG_INSTALL wget gnupg
        wget -q -O - https://dl.google.com/linux/linux_signing_key.pub | apt-key add -
        echo "deb [arch=amd64] http://dl.google.com/linux/chrome/deb/ stable main" > /etc/apt/sources.list.d/google-chrome.list
        $PKG_UPDATE
    else
        $PKG_INSTALL fedora-workstation-repositories
        dnf config-manager setopt google-chrome.enabled=1
    fi
    $PKG_INSTALL "$CHROME_PKG"
fi

# Install Xvfb (virtual display)
echo "📦 Installing Xvfb..."
$PKG_INSTALL xvfb

# Install Python dependencies
echo "📦 Installing Python packages..."
$PIP_BIN install --upgrade pip
$PIP_BIN install nodriver opencv-python-headless httpx Pillow

# Install project requirements
if [ -f requirements.txt ]; then
    $PIP_BIN install -r requirements.txt
fi

# Install Playwright browser for optional 9Router bulk-add helper
if command -v playwright &> /dev/null; then
    playwright install chromium || true
fi

# Create config if not exists
if [ ! -f config.json ]; then
    cp config.example.json config.json
    echo "⚙️  Created config.json from template — edit with your settings"
fi

echo ""
echo "✅ Setup complete!"
echo ""
echo "Usage:"
echo "  xvfb-run --auto-servernum python main.py --accounts 1"
echo ""
echo "With proxy:"
echo "  xvfb-run --auto-servernum python main.py --accounts 5 --proxy http://user:pass@host:port"
