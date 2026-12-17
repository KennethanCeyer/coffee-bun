#!/usr/bin/env bash
# End-to-end functional test suite exercising the REAL compiled Coffee Bun binary
# across install, upgrade/update, dry-run, dependency ordering, hooks, and PR tool addition flows.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUN_BIN="${BUN_BIN:-$ROOT_DIR/bin/bun}"

if [ ! -x "$BUN_BIN" ]; then
    echo "[e2e] Building native bun binary..."
    mkdir -p "$ROOT_DIR/bin"
    (cd "$ROOT_DIR" && up build -O2 -o "$BUN_BIN" src/main.up)
fi

SANDBOX="$(mktemp -d "${TMPDIR:-/tmp}/coffee-bun-e2e.XXXXXX")"
cleanup() {
    rm -rf "$SANDBOX"
}
trap cleanup EXIT

FAKE_HOME="$SANDBOX/home"
FAKE_BIN="$SANDBOX/bin"
BREW_STATE="$SANDBOX/brew-state"
UPSTREAM_REPO="$SANDBOX/upstream-plugin.git"
WORK_CLONE="$SANDBOX/work-clone"

mkdir -p "$FAKE_HOME" "$FAKE_BIN" "$BREW_STATE"

# 1. Create a real local bare git repo to test git_repo install & git pull upgrade
git init --bare "$UPSTREAM_REPO" >/dev/null 2>&1
git clone "$UPSTREAM_REPO" "$WORK_CLONE" >/dev/null 2>&1
(
    cd "$WORK_CLONE"
    git config user.name "E2E Bot"
    git config user.email "e2e@coffee-bun.test"
    echo "v1" > README.md
    git add README.md
    git commit -m "initial v1" >/dev/null 2>&1
    git push origin HEAD >/dev/null 2>&1
)
REV_V1="$(git -C "$WORK_CLONE" rev-parse --short HEAD)"

# 2. Create a realistic fake `brew` shim in sandbox PATH that installs real executable tools
cat <<'SHIM' > "$FAKE_BIN/brew"
#!/usr/bin/env bash
set -euo pipefail
STATE_DIR="${COFFEE_BUN_E2E_BREW_STATE:?}"
BIN_DIR="${COFFEE_BUN_E2E_FAKE_BIN:?}"

install_pkg() {
    local pkg="$1"
    local ver="${2:-}"
    if [ -z "$ver" ]; then
        if [ -f "$STATE_DIR/avail-$pkg" ]; then
            ver="$(cat "$STATE_DIR/avail-$pkg")"
        else
            ver="1.0.0"
        fi
    fi
    echo "$ver" > "$STATE_DIR/inst-$pkg"
    # Do not shadow core host binaries (git, python3, etc.) needed by the E2E harness itself
    case "$pkg" in
        git|python|gcc|node|go|openjdk)
            return 0
            ;;
    esac
    cat <<EOF > "$BIN_DIR/$pkg"
#!/usr/bin/env bash
echo "$pkg $ver"
EOF
    chmod +x "$BIN_DIR/$pkg"
}

cmd="${1:-}"
shift || true
case "$cmd" in
    --version)
        echo "Homebrew 4.4.0 (e2e-sandbox)"
        ;;
    --prefix)
        echo "$BIN_DIR"
        ;;
    update)
        echo "Already up-to-date."
        ;;
    list)
        if [ "${1:-}" = "--formula" ]; then
            for f in "$STATE_DIR"/inst-*; do
                [ -e "$f" ] || continue
                basename "$f" | sed 's/^inst-//'
            done
        fi
        ;;
    install)
        pkg="${1:-}"
        if [ "$pkg" = "--cask" ]; then pkg="${2:-}"; fi
        install_pkg "$pkg"
        echo "==> Installed $pkg"
        ;;
    upgrade)
        pkg="${1:-}"
        if [ "$pkg" = "--cask" ]; then pkg="${2:-}"; fi
        install_pkg "$pkg"
        echo "==> Upgraded $pkg"
        ;;
    outdated)
        # Emit brew outdated --json=v2 for any installed package whose inst != avail
        printf '{"formulae":['
        first=1
        for f in "$STATE_DIR"/inst-*; do
            [ -e "$f" ] || continue
            pkg="$(basename "$f" | sed 's/^inst-//')"
            inst="$(cat "$f")"
            avail="$inst"
            if [ -f "$STATE_DIR/avail-$pkg" ]; then
                avail="$(cat "$STATE_DIR/avail-$pkg")"
            fi
            if [ "$inst" != "$avail" ]; then
                if [ "$first" -eq 0 ]; then printf ','; fi
                printf '{"name":"%s","installed_versions":["%s"],"current_version":"%s"}' "$pkg" "$inst" "$avail"
                first=0
            fi
        done
        printf '],"casks":[]}\n'
        ;;
    *)
        exit 0
        ;;
esac
SHIM
chmod +x "$FAKE_BIN/brew"

# Seed initial available versions
echo "0.9.5" > "$BREW_STATE/avail-zoxide"
echo "0.43.0" > "$BREW_STATE/avail-lazygit"

# Helper to run bun inside our completely isolated sandbox environment
run_bun() {
    HOME="$FAKE_HOME" \
    BUN_OS="darwin" \
    COFFEE_BUN_E2E_BREW_STATE="$BREW_STATE" \
    COFFEE_BUN_E2E_FAKE_BIN="$FAKE_BIN" \
    PATH="$FAKE_BIN:/usr/bin:/bin" \
    "$BUN_BIN" --no-color "$@"
}

assert_contains() {
    local haystack="$1"
    local needle="$2"
    local label="$3"
    if ! printf '%s\n' "$haystack" | grep -Fq "$needle"; then
        echo "[FAIL] $label: expected output to contain '$needle'"
        echo "--- actual output ---"
        printf '%s\n' "$haystack"
        echo "---------------------"
        exit 1
    fi
}

echo "=== [1/5] Baseline validation & catalog listing ==="
VAL_OUT="$(run_bun validate)"
assert_contains "$VAL_OUT" "Catalog is valid" "built-in catalog validation"

LIST_OUT="$(run_bun list)"
assert_contains "$LIST_OUT" "Coffee Bun Package Catalog (darwin)" "catalog list header"
assert_contains "$LIST_OUT" "zoxide" "catalog list includes zoxide"
echo "  PASS: built-in catalog valid and listed"

echo "=== [2/5] Real Install Flow (dry-run, hooks, dependencies, brew shim, git clone, shell config) ==="
TEAM_YAML="$SANDBOX/team-bun.yaml"
cat <<EOF > "$TEAM_YAML"
version: "1.0"
hooks:
  pre_install: "echo pre-ran > ~/pre-hook.marker"
  post_install: "echo post-ran > ~/post-hook.marker"
packages:
  - id: sample-base
    name: "Sample Base"
    description: "Base prerequisite package"
    category: "Modern CLI Utilities"
    type: "script"
    check_file: "~/sample-base.ok"
    install_cmd: "echo base-installed > ~/sample-base.ok"
  - id: sample-plugin
    name: "Sample Git Plugin"
    description: "Git-managed plugin depending on sample-base"
    category: "Modern CLI Utilities"
    type: "git_repo"
    git_url: "$UPSTREAM_REPO"
    install_path: "~/sample-plugin"
    dependencies: [sample-base]
EOF

# Confirm dry-run previews without touching filesystem
DRY_OUT="$(run_bun -C "$TEAM_YAML" --dry-run install zoxide sample-plugin)"
assert_contains "$DRY_OUT" "[dry-run] brew install zoxide" "dry-run zoxide command"
assert_contains "$DRY_OUT" "(auto-dep)" "dry-run auto-dep annotation for sample-base"
assert_contains "$DRY_OUT" "[dry-run] git clone --depth 1" "dry-run git clone command"
[ ! -f "$FAKE_HOME/pre-hook.marker" ] || { echo "[FAIL] dry-run executed pre_install hook"; exit 1; }
[ ! -f "$FAKE_BIN/zoxide" ] || { echo "[FAIL] dry-run installed zoxide"; exit 1; }

# Execute real install of zoxide + sample-plugin (should auto-install sample-base first!)
INST_OUT="$(run_bun -C "$TEAM_YAML" install zoxide sample-plugin)"
assert_contains "$INST_OUT" "[OK] Pre-Install Hook" "pre_install hook ran"
assert_contains "$INST_OUT" "[OK] Sample Base" "dependency sample-base auto-installed"
assert_contains "$INST_OUT" "[OK] Sample Git Plugin" "git_repo sample-plugin installed"
assert_contains "$INST_OUT" "[OK] Zoxide" "zoxide installed"
assert_contains "$INST_OUT" "[OK] Post-Install Hook" "post_install hook ran"

[ -f "$FAKE_HOME/pre-hook.marker" ] || { echo "[FAIL] missing pre-hook marker"; exit 1; }
[ -f "$FAKE_HOME/post-hook.marker" ] || { echo "[FAIL] missing post-hook marker"; exit 1; }
[ -x "$FAKE_BIN/zoxide" ] || { echo "[FAIL] zoxide binary not created"; exit 1; }
[ -d "$FAKE_HOME/sample-plugin/.git" ] || { echo "[FAIL] sample-plugin git repo not cloned"; exit 1; }
grep -Fq "zoxide init zsh" "$FAKE_HOME/.zshrc" || { echo "[FAIL] zoxide shell hook missing in ~/.zshrc"; exit 1; }

# Verify bun check reflects real installed versions & git SHA
CHK_AFTER_INST="$(run_bun -C "$TEAM_YAML" check)"
assert_contains "$CHK_AFTER_INST" "zoxide 0.9.5" "zoxide version detected after install"
assert_contains "$CHK_AFTER_INST" "$REV_V1" "git plugin commit SHA detected after install"

# Verify idempotency (re-installing installed packages is a clean no-op)
IDEM_OUT="$(run_bun -C "$TEAM_YAML" install zoxide sample-plugin)"
assert_contains "$IDEM_OUT" "Everything is already installed" "idempotent reinstall"

# Verify unknown target fails with non-zero exit code
if run_bun install totally-nonexistent-pkg >/dev/null 2>&1; then
    echo "[FAIL] expected unknown package install to exit non-zero"
    exit 1
fi

# Verify failing install command propagates non-zero exit code
FAIL_YAML="$SANDBOX/fail.yaml"
cat <<'EOF' > "$FAIL_YAML"
version: "1.0"
packages:
  - id: broken-tool
    name: "Broken Tool"
    description: "Intentionally fails install"
    category: "Modern CLI Utilities"
    type: "script"
    check_file: "~/broken.ok"
    install_cmd: "exit 42"
EOF
if run_bun -C "$FAIL_YAML" install broken-tool >/dev/null 2>&1; then
    echo "[FAIL] expected failed install to exit non-zero"
    exit 1
fi
echo "  PASS: install, dry-run, hooks, dependency ordering, shell config, idempotency & error codes"

echo "=== [3/5] Real Upgrade Flow (outdated detection, targeted upgrade, git pull, check) ==="
# Bump upstream zoxide version AND push a new commit to upstream git plugin repo
echo "0.9.6" > "$BREW_STATE/avail-zoxide"
(
    cd "$WORK_CLONE"
    echo "v2" > README.md
    git add README.md
    git commit -m "release v2" >/dev/null 2>&1
    git push origin HEAD >/dev/null 2>&1
)
REV_V2="$(git -C "$WORK_CLONE" rev-parse --short HEAD)"
[ "$REV_V1" != "$REV_V2" ] || { echo "[FAIL] expected git commit hash to advance"; exit 1; }

CHK_OUTDATED="$(run_bun -C "$TEAM_YAML" check)"
assert_contains "$CHK_OUTDATED" "[UPD]" "outdated badge shown"
assert_contains "$CHK_OUTDATED" "0.9.5 -> 0.9.6" "version diff shown"

# Dry-run upgrade leaves version untouched
DRY_UPD="$(run_bun -C "$TEAM_YAML" --dry-run upgrade zoxide)"
assert_contains "$DRY_UPD" "[dry-run] brew upgrade zoxide" "dry-run upgrade preview"
[ "$(cat "$BREW_STATE/inst-zoxide")" = "0.9.5" ] || { echo "[FAIL] dry-run modified zoxide version"; exit 1; }

# Targeted upgrade (`bun upgrade zoxide`) upgrades ONLY zoxide
UPD_ZOX="$(run_bun -C "$TEAM_YAML" upgrade zoxide)"
assert_contains "$UPD_ZOX" "[OK] Zoxide" "targeted zoxide upgrade"
[ "$(cat "$BREW_STATE/inst-zoxide")" = "0.9.6" ] || { echo "[FAIL] zoxide was not upgraded to 0.9.6"; exit 1; }
[ "$(git -C "$FAKE_HOME/sample-plugin" rev-parse --short HEAD)" = "$REV_V1" ] || { echo "[FAIL] targeted upgrade should not touch sample-plugin"; exit 1; }

# Full update (`bun update`) pulls latest commit for sample-plugin
UPD_ALL="$(run_bun -C "$TEAM_YAML" update)"
assert_contains "$UPD_ALL" "[OK] Sample Git Plugin" "git_repo plugin upgraded via git pull"
[ "$(git -C "$FAKE_HOME/sample-plugin" rev-parse --short HEAD)" = "$REV_V2" ] || { echo "[FAIL] sample-plugin did not pull new commit $REV_V2"; exit 1; }

# Re-check confirms 0 outdated and new versions
CHK_CLEAN="$(run_bun -C "$TEAM_YAML" check)"
assert_contains "$CHK_CLEAN" "0 outdated" "zero outdated after upgrade"
assert_contains "$CHK_CLEAN" "zoxide 0.9.6" "upgraded zoxide version reflected"
assert_contains "$CHK_CLEAN" "$REV_V2" "upgraded git commit SHA reflected"
echo "  PASS: outdated detection, dry-run upgrade, targeted upgrade, git pull upgrade"

echo "=== [4/5] Contributor PR Tool-Addition Flow (valid PR + broken PR rejection) ==="
PR_GOOD_YAML="$SANDBOX/pr-add-lazygit.yaml"
cat <<'EOF' > "$PR_GOOD_YAML"
version: "1.0"
packages:
  - id: lazygit
    name: "Lazygit"
    description: "Simple terminal UI for git commands"
    category: "Modern CLI Utilities"
    type: "brew_formula"
    brew_name: "lazygit"
    apt_name: "lazygit"
    winget_id: "JesseDuffield.lazygit"
    binary_name: "lazygit"
    check_cmd: "lazygit --version"
EOF

PR_VAL_OK="$(run_bun -C "$PR_GOOD_YAML" validate)"
assert_contains "$PR_VAL_OK" "Catalog is valid" "contributor PR yaml validation"

PR_INST="$(run_bun -C "$PR_GOOD_YAML" install lazygit)"
assert_contains "$PR_INST" "[OK] Lazygit" "contributor PR tool installed"

PR_CHK1="$(run_bun -C "$PR_GOOD_YAML" check)"
assert_contains "$PR_CHK1" "lazygit 0.43.0" "contributor PR tool version detected"

# Test outdated detection on tool with BOTH check_cmd + brew_name, then upgrade
echo "0.44.1" > "$BREW_STATE/avail-lazygit"
PR_CHK2="$(run_bun -C "$PR_GOOD_YAML" check)"
assert_contains "$PR_CHK2" "0.43.0 -> 0.44.1" "outdated detection for check_cmd + brew_name tool"

run_bun -C "$PR_GOOD_YAML" upgrade lazygit >/dev/null
PR_CHK3="$(run_bun -C "$PR_GOOD_YAML" check)"
assert_contains "$PR_CHK3" "lazygit 0.44.1" "contributor PR tool upgraded"

# Confirm Brewfile automatically picks up contributor's new tool
BF_OUT="$(run_bun -C "$PR_GOOD_YAML" brew brewfile)"
assert_contains "$BF_OUT" 'brew "lazygit"' "Brewfile includes contributor PR tool"

# Negative guardrail: broken PR submission fails `bun validate` cleanly
PR_BAD_YAML="$SANDBOX/pr-broken.yaml"
cat <<'EOF' > "$PR_BAD_YAML"
version: "1.0"
groups:
  - category: "Community Tools"
    title: "Community"
    packages: [missing-from-packages]
packages:
  - id: Bad_Name!
    name: ""
    category: "Community Tools"
    type: "unknown_type"
    dependencies: [ghost-dep]
EOF
set +e
PR_VAL_BAD="$(run_bun -C "$PR_BAD_YAML" validate 2>&1)"
PR_BAD_RC=$?
set -e
[ "$PR_BAD_RC" -ne 0 ] || { echo "[FAIL] expected broken PR yaml to fail validation"; exit 1; }
assert_contains "$PR_VAL_BAD" "not defined in packages" "broken PR dangling group detected"
assert_contains "$PR_VAL_BAD" "Unknown dependency" "broken PR unknown dependency detected"
echo "  PASS: contributor PR tool addition & broken PR guardrail verified"

echo "=== [5/5] Developer UX: bun init, JSON outputs, --missing/--outdated filters, doctor --offline/--strict ==="
INIT_YAML="$SANDBOX/starter/bun.yaml"
INIT_DRY="$(run_bun init --dry-run)"
assert_contains "$INIT_DRY" "id: lazygit" "bun init --dry-run previews starter YAML"
[ ! -f "$INIT_YAML" ] || { echo "[FAIL] bun init --dry-run created file"; exit 1; }

INIT_OUT="$(run_bun init "$INIT_YAML")"
assert_contains "$INIT_OUT" "Created starter manifest" "bun init creates manifest"
[ -f "$INIT_YAML" ] || { echo "[FAIL] bun init did not write file"; exit 1; }

# Overwrite protection without --force
if run_bun init "$INIT_YAML" >/dev/null 2>&1; then
    echo "[FAIL] expected bun init without --force to fail on existing file"
    exit 1
fi
run_bun init "$INIT_YAML" --force >/dev/null

# Validate JSON output on generated manifest
VAL_JSON="$(run_bun -C "$INIT_YAML" validate --json)"
assert_contains "$VAL_JSON" '"valid":true' "validate --json reports valid:true"

# Check JSON + list JSON + doctor --offline --json
CHK_JSON="$(run_bun -C "$TEAM_YAML" check --json)"
assert_contains "$CHK_JSON" '"summary":' "check --json includes summary"
assert_contains "$CHK_JSON" '"id":"zoxide"' "check --json includes zoxide"

LIST_JSON="$(run_bun list --json)"
assert_contains "$LIST_JSON" '"platform":"darwin"' "list --json includes platform"

DOC_JSON="$(run_bun doctor --offline --json)"
assert_contains "$DOC_JSON" '"remediations":' "doctor --offline --json includes remediations"
assert_contains "$DOC_JSON" 'Skipped (--offline mode)' "doctor --offline skips network"

# Check --missing filter excludes already-installed zoxide
CHK_MISS="$(run_bun -C "$TEAM_YAML" check --missing)"
if printf '%s\n' "$CHK_MISS" | grep -Fq "zoxide 0.9.6"; then
    echo "[FAIL] check --missing should not list installed zoxide"
    exit 1
fi

# Upgrade --outdated skips already up-to-date zoxide cleanly
UPD_OUTD_NOOP="$(run_bun -C "$TEAM_YAML" upgrade --outdated zoxide)"
assert_contains "$UPD_OUTD_NOOP" "already up to date" "upgrade --outdated no-op when up to date"
echo "  PASS: bun init, JSON outputs, filters, doctor --offline, and upgrade --outdated verified"

echo ""
echo "[OK] All 5 Coffee Bun real-binary E2E functional test suites passed!"
