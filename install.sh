#!/usr/bin/env bash
#
# Coffee Bun (bun) installer for macOS, Linux, and WSL
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/KennethanCeyer/coffee-bun/main/install.sh | bash
#
set -euo pipefail

REPO="${COFFEE_BUN_REPO:-KennethanCeyer/coffee-bun}"
BIN_DIR="${COFFEE_BUN_INSTALL_DIR:-$HOME/.local/bin}"
VERSION="${COFFEE_BUN_VERSION:-latest}"
FROM_SOURCE="${COFFEE_BUN_FROM_SOURCE:-0}"
REPO_URL="${COFFEE_BUN_REPO_URL:-https://github.com/${REPO}.git}"
REPO_REF="${COFFEE_BUN_REF:-main}"

OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
ARCH="$(uname -m)"

case "$OS" in
    darwin) OS="darwin" ;;
    linux)  OS="linux" ;;
    *)
        printf 'err  unsupported Unix OS: %s (for Windows run install.ps1 in PowerShell)\n' "$OS" >&2
        exit 1
        ;;
esac

case "$ARCH" in
    x86_64|amd64) ARCH="x86_64" ;;
    arm64|aarch64)
        if [ "$OS" = "darwin" ]; then
            ARCH="arm64"
        else
            ARCH="aarch64"
        fi
        ;;
    *)
        printf 'err  unsupported architecture: %s\n' "$ARCH" >&2
        exit 1
        ;;
esac

printf 'ok   operating system %s (%s)\n' "$OS" "$ARCH"

fetch() {
    url="$1"
    dest="$2"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$url" -o "$dest"
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$dest" "$url"
    else
        printf 'err  curl or wget is required to download %s\n' "$url" >&2
        exit 1
    fi
}

resolve_latest_tag() {
    latest_url="https://github.com/${REPO}/releases/latest"
    if command -v curl >/dev/null 2>&1; then
        eff=$(curl -fsSL -o /dev/null -w '%{url_effective}' "$latest_url" 2>/dev/null || true)
        case "$eff" in
            */releases/tag/*)
                printf '%s\n' "${eff##*/releases/tag/}"
                return 0
                ;;
        esac
    fi
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null \
            | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1 || true
    fi
}

sha256_file() {
    target="$1"
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$target" | awk '{print tolower($1)}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$target" | awk '{print tolower($1)}'
    else
        printf ''
    fi
}

mkdir -p "$BIN_DIR"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/coffee-bun-install.XXXXXX")"
cleanup() {
    rm -rf "$TMP_DIR"
}
trap cleanup EXIT

install_from_release() {
    if [ "$VERSION" = "latest" ]; then
        TAG="$(resolve_latest_tag)"
    else
        case "$VERSION" in
            v*) TAG="$VERSION" ;;
            *)  TAG="v$VERSION" ;;
        esac
    fi

    if [ -z "${TAG:-}" ]; then
        return 1
    fi

    ARCHIVE="coffee-bun-${TAG}-${OS}-${ARCH}.tar.gz"
    BASE_URL="https://github.com/${REPO}/releases/download/${TAG}"
    ARCHIVE_PATH="${TMP_DIR}/${ARCHIVE}"
    SUMS_PATH="${TMP_DIR}/SHA256SUMS.txt"

    printf 'info downloading %s...\n' "$ARCHIVE"
    if ! fetch "${BASE_URL}/${ARCHIVE}" "$ARCHIVE_PATH" 2>/dev/null; then
        return 1
    fi

    if fetch "${BASE_URL}/SHA256SUMS.txt" "$SUMS_PATH" 2>/dev/null; then
        EXPECTED=$(awk -v f="$ARCHIVE" '$2 == f || $2 == "*" f {print tolower($1); exit}' "$SUMS_PATH")
        ACTUAL=$(sha256_file "$ARCHIVE_PATH")
        if [ -n "$EXPECTED" ] && [ -n "$ACTUAL" ] && [ "$EXPECTED" != "$ACTUAL" ]; then
            printf 'err  SHA-256 mismatch for %s (expected %s, got %s)\n' "$ARCHIVE" "$EXPECTED" "$ACTUAL" >&2
            exit 1
        fi
        if [ -n "$EXPECTED" ] && [ -n "$ACTUAL" ]; then
            printf 'ok   verified SHA-256 (%s)\n' "${ACTUAL:0:12}..."
        fi
    fi

    tar -xzf "$ARCHIVE_PATH" -C "$TMP_DIR"
    SRC_BIN=""
    if [ -f "${TMP_DIR}/bin/bun" ]; then
        SRC_BIN="${TMP_DIR}/bin/bun"
    elif [ -f "${TMP_DIR}/bun" ]; then
        SRC_BIN="${TMP_DIR}/bun"
    fi
    if [ -z "$SRC_BIN" ]; then
        return 1
    fi

    rm -f "$BIN_DIR/bun" "$BIN_DIR/coffee-bun"
    install -m 755 "$SRC_BIN" "$BIN_DIR/bun"
    return 0
}

install_from_source() {
    if ! command -v up >/dev/null 2>&1; then
        printf 'info up compiler not found; installing up to ~/.local/bin...\n'
        curl -fsSL https://raw.githubusercontent.com/KennethanCeyer/up/main/install.sh | sh
        export PATH="$HOME/.local/bin:$PATH"
    fi
    if ! command -v up >/dev/null 2>&1; then
        printf 'err  up compiler not found on PATH (install from https://uplang.dev/install)\n' >&2
        exit 1
    fi

    if [ -f "$PWD/src/main.up" ] && [ -f "$PWD/upkg.toml" ] && grep -q 'name = "coffee-bun"' "$PWD/upkg.toml" 2>/dev/null; then
        SRC_DIR="$PWD"
    else
        SRC_DIR="$TMP_DIR/src"
        git clone --depth 1 --branch "$REPO_REF" "$REPO_URL" "$SRC_DIR"
    fi

    rm -f "$BIN_DIR/bun" "$BIN_DIR/coffee-bun"
    (cd "$SRC_DIR" && up build -O2 -o "$BIN_DIR/bun" src/main.up)
    chmod +x "$BIN_DIR/bun"
}

INSTALLED_PREBUILT=0
if [ "$FROM_SOURCE" != "1" ]; then
    if install_from_release; then
        INSTALLED_PREBUILT=1
    else
        printf 'info prebuilt archive unavailable for %s/%s; falling back to source build...\n' "$OS" "$ARCH"
    fi
fi

if [ "$INSTALLED_PREBUILT" -eq 0 ]; then
    install_from_source
fi

if [ "$OS" = "darwin" ] && command -v codesign >/dev/null 2>&1; then
    codesign -s - -f "$BIN_DIR/bun" 2>/dev/null || true
fi
ln -sf "$BIN_DIR/bun" "$BIN_DIR/coffee-bun"

for RC_FILE in "$HOME/.zshrc" "$HOME/.zprofile" "$HOME/.bashrc" "$HOME/.profile"; do
    if [ -f "$RC_FILE" ]; then
        if ! grep -q 'HOME/.local/bin' "$RC_FILE" 2>/dev/null; then
            printf '\n# Added by Coffee Bun\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$RC_FILE"
        fi
    fi
done

VER_LINE="$("$BIN_DIR/bun" version --no-color | grep -E 'Coffee Bun v' | head -n 1 | xargs || printf 'Coffee Bun')"
printf 'ok   installed %s -> %s/bun (alias: coffee-bun)\n' "$VER_LINE" "$BIN_DIR"
printf 'info run "bun" for Tree TUI, "bun check", "bun doctor", or "bun brew status"\n'
