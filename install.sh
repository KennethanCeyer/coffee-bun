#!/usr/bin/env bash
#
# Coffee Bun (bun) installer for macOS and Linux (built natively in up)
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/KennethanCeyer/coffee-bun/main/install.sh | bash
#
set -euo pipefail

BIN_DIR="${COFFEE_BUN_INSTALL_DIR:-$HOME/.local/bin}"
REPO_URL="${COFFEE_BUN_REPO_URL:-https://github.com/KennethanCeyer/coffee-bun.git}"
REPO_REF="${COFFEE_BUN_REF:-main}"
SRC_CACHE="$HOME/.coffee-bun"

OS="$(uname -s)"
ARCH="$(uname -m)"
if [ "$OS" != "Darwin" ] && [ "$OS" != "Linux" ]; then
    printf 'err  unsupported Unix OS: %s (for Windows run install.ps1 in PowerShell)\n' "$OS" >&2
    exit 1
fi

printf 'ok   operating system %s (%s)\n' "$OS" "$ARCH"

# 1. Ensure up compiler is available
if ! command -v up >/dev/null 2>&1; then
    printf 'info up compiler not found; installing up to ~/.local/bin...\n'
    curl -fsSL https://raw.githubusercontent.com/KennethanCeyer/up/main/install.sh | sh
    export PATH="$HOME/.local/bin:$PATH"
fi

if ! command -v up >/dev/null 2>&1; then
    printf 'err  up compiler still not on PATH (install from https://uplang.dev/install)\n' >&2
    exit 1
fi
printf 'ok   compiler %s\n' "$(up version)"

# 2. Locate or clone Coffee Bun source
mkdir -p "$BIN_DIR"
if [ -f "$PWD/src/main.up" ] && [ -f "$PWD/upkg.toml" ] && grep -q 'name = "coffee-bun"' "$PWD/upkg.toml" 2>/dev/null; then
    SRC_DIR="$PWD"
    printf 'info building coffee-bun from current directory\n'
else
    SRC_DIR="$SRC_CACHE"
    if [ -d "$SRC_DIR/.git" ]; then
        printf 'info updating existing source at %s\n' "$SRC_DIR"
        git -C "$SRC_DIR" fetch --depth 1 origin "$REPO_REF"
        git -C "$SRC_DIR" checkout -q FETCH_HEAD
    else
        rm -rf "$SRC_DIR"
        printf 'info cloning coffee-bun (%s) into %s\n' "$REPO_REF" "$SRC_DIR"
        git clone --depth 1 --branch "$REPO_REF" "$REPO_URL" "$SRC_DIR"
    fi
fi

# 3. Compile native binary with up and link aliases
rm -f "$BIN_DIR/bun" "$BIN_DIR/coffee-bun"
(cd "$SRC_DIR" && up build -O2 -o "$BIN_DIR/bun" src/main.up)
chmod +x "$BIN_DIR/bun"
if [ "$OS" = "Darwin" ] && command -v codesign >/dev/null 2>&1; then
    codesign -s - -f "$BIN_DIR/bun" 2>/dev/null || true
fi
ln -sf "$BIN_DIR/bun" "$BIN_DIR/coffee-bun"

# 4. Ensure ~/.local/bin is in PATH in shell rc files
for RC_FILE in "$HOME/.zshrc" "$HOME/.zprofile" "$HOME/.bashrc" "$HOME/.profile"; do
    if [ -f "$RC_FILE" ]; then
        if ! grep -q 'HOME/.local/bin' "$RC_FILE" 2>/dev/null; then
            printf '\n# Added by Coffee Bun\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$RC_FILE"
        fi
    fi
done

printf 'ok   installed %s -> %s/bun (alias: coffee-bun)\n' "$("$BIN_DIR/bun" version --no-color | tail -n 2 | head -n 1 | xargs)" "$BIN_DIR"
printf 'info run "bun" for Tree TUI, "bun check", "bun doctor", or "bun brew status"\n'
