<h1 align="center">coffee-bun Customization & Enterprise Guide</h1>

coffee-bun is architected from the ground up to support seamless organization-specific customization. Whether you need to distribute company-internal CLI tools, configure enterprise VPN profiles, connect to private package registries, or manage standardized developer presets across an engineering department, coffee-bun provides a clean, two-tier customization framework:

1. **Declarative Configuration (Zero source edits)**: Define company tools, categories, and lifecycle hooks in a clean YAML specification (`bun.yaml` or `/etc/coffee-bun/bun.yaml`).
2. **Code-as-Documentation Architecture**: Clean, modular `up` modules where each domain is a self-documenting package specification.

---

## 1. Declarative Configuration (`bun.yaml`)

You can introduce new packages, override existing tools, organize custom categories, and hook into installation lifecycles without recompiling source code.

<p align="center">
  <img src="./assets/pr_flow_dark.svg#gh-dark-mode-only" width="760" alt="Validating and dry-running a custom bun.yaml profile" />
  <img src="./assets/pr_flow_light.svg#gh-light-mode-only" width="760" alt="Validating and dry-running a custom bun.yaml profile" />
</p>

### Quick 3-Step Team Workflow

Before rolling out a new `bun.yaml` to teammates or MDM, validate and preview it safely:

```bash
# 1. Validate IDs, group references, dependencies, and install/detection specs
bun -C ./bun.yaml validate

# 2. Preview exact install commands without modifying your workstation
bun -C ./bun.yaml --dry-run install all

# 3. Apply the team profile and verify health
bun -C ./bun.yaml install all && bun -C ./bun.yaml doctor
```

### Configuration Resolution Order

coffee-bun automatically discovers and merges configurations using the following precedence (highest priority to lowest):

1. **Explicit CLI Flag**: `bun --config /path/to/custom.yaml` or environment variable `BUN_CONFIG=/path/to/custom.yaml`.
2. **Project / Workspace Root**: `./bun.yaml`, `./.bun.yaml`, or `./coffee-bun.yaml` (ideal for team repositories).
3. **User Personal Profile**: `~/.config/coffee-bun/bun.yaml`, `~/.config/coffee-bun/config.yaml`, `~/.bun.yaml`, or `~/.coffee-bun.yaml`.
4. **System / MDM Provisioned**: `/etc/coffee-bun/bun.yaml` or `/etc/coffee-bun/config.yaml` (ideal for IT/MDM deployment via Jamf, Kandji, or Fleet).

---

## 2. Complete YAML Schema Reference

Create a `bun.yaml` file with the following schema:

```yaml
version: "1.0"

# Lifecycle hooks executed before and after the parallel installation engine
hooks:
  pre_install: |
    echo "[onboarding] Verifying corporate network access..."
  post_install: |
    echo "[onboarding] Standardizing git and corporate environment..."
    git config --global user.email "$(whoami)@acme.corp"

# Custom Category Groups in the Tree TUI
groups:
  - category: "Acme Security"
    title: "Corporate Security & VPN"
    description: "Enterprise WireGuard VPN, 1Password, and device certificates"
    icon: "[sec]"
    packages:
      - acme-wireguard
      - 1password-cli
      - acme-cert-check

  - category: "Backend Stack"
    title: "Acme Backend Engineering Stack"
    description: "Docker engine, PostgreSQL client, and Kubernetes toolset"
    icon: "[corp]"
    packages:
      - orbstack
      - kubectl
      - acme-dev-cli

# Package Specifications
packages:
  # 1. Custom Shell Script Package
  - id: acme-wireguard
    name: "Acme WireGuard VPN"
    description: "Corporate VPN tunnel client with single sign-on"
    category: "Acme Security"
    type: "script"
    check_cmd: "scutil --nc status 'AcmeVPN' 2>/dev/null | grep -q 'Connected' && echo 'Connected' || false"
    check_file: "/Library/Application Support/Acme/vpn.conf"
    install_cmd: |
      curl -fsSL https://internal.acme.corp/vpn/setup-mac.sh | bash
    requires_sudo: true
    sudo_snippet: "sudo /Library/Application Support/Acme/vpn-helper --install"

  # 2. Homebrew Formula / Tap
  - id: acme-dev-cli
    name: "Acme Deployer CLI"
    description: "Internal microservices orchestrator and deployment CLI"
    category: "Backend Stack"
    type: "brew_formula"
    brew_name: "acme-corp/tap/acme-cli"
    binary_name: "acme"
    check_cmd: "acme version"

  # 3. Homebrew GUI Application (Cask)
  - id: orbstack
    name: "OrbStack"
    description: "Fast, light, and battery-friendly Docker container runtime"
    category: "Backend Stack"
    type: "brew_cask"
    brew_name: "orbstack"
    is_cask: true
    app_path: "/Applications/OrbStack.app"

  # 4. Git Repository Package
  - id: acme-dotfiles
    name: "Acme Team Dotfiles"
    description: "Standardized team shell aliases and editor configurations"
    category: "Backend Stack"
    type: "git_repo"
    git_url: "https://github.com/acme-corp/developer-dotfiles.git"
    install_path: "~/.config/acme-dotfiles"

  # 5. Overriding a Core Package (e.g. customized Go or Git)
  - id: git
    name: "Enterprise Git"
    description: "Git configured with Acme internal commit signing"
    env:
      GIT_AUTHOR_NAME: "Acme Developer"
```

---

## 3. Package Field Specification

| Field | Type | Description |
|---|---|---|
| `id` | string | Unique identifier for the package. If matches an existing core package ID, it overrides that package. |
| `name` | string | Human-readable name rendered in the TUI, tables, and logs. |
| `description` | string | Functional explanation shown in the tree and inspector views. |
| `category` | string | Category domain name. Custom categories automatically receive group headers. |
| `type` | string | `brew_formula`, `brew_cask`, `script`, `command`, `git_repo`, `font`, `custom`. |
| `brew_name` | string | Formula or cask identifier passed to Homebrew (supports third-party taps). |
| `is_cask` | boolean | Set `true` if the package is a macOS GUI desktop app installed via `brew install --cask`. |
| `binary_name` | string | Name of the executable tested via `PATH` lookup (`exec.LookPath`). |
| `app_path` | string | Path to application bundle (e.g. `/Applications/Slack.app` or `~/Applications/...`). |
| `git_url` | string | Git remote URL cloned during installation. |
| `install_path` | string | Destination directory for cloned git repositories or downloaded resources (supports `~`). |
| `check_cmd` | string | Shell command executed via `bash -c`. If exit code is 0, the first stdout line is captured as `Version`. |
| `check_file` | string | Path to a file or directory whose existence confirms installation (supports `~`). |
| `install_cmd` | string | Shell command or multi-line script executed during installation with live stdout streaming. |
| `update_cmd` | string | Shell command executed during `bun update`. |
| `env` | map | Key-value pairs injected into the environment during installation command execution. |
| `requires_sudo` | boolean | Set `true` if manual user elevation or sudo credentials are required. |
| `sudo_snippet` | string | Exact command snippet displayed to the user when manual intervention is needed. |

---

## 4. Enterprise Recipes

### Recipe A: Corporate Private Package Registries

When engineers need internal npm, pip, and Go module proxy settings configured during laptop setup:

```yaml
version: "1.0"
hooks:
  post_install: |
    # Configure internal npm registry
    npm config set registry https://npm.acme.corp/
    # Configure internal pip index
    mkdir -p ~/.pip
    cat <<EOF > ~/.pip/pip.conf
    [global]
    index-url = https://artifactory.acme.corp/api/pypi/pypi-remote/simple
    EOF
    # Configure GOPROXY
    go env -w GOPROXY="https://goproxy.acme.corp,direct"
    go env -w GONOSUMDB="github.com/acme-corp/*"
```

### Recipe B: Organization-Wide MDM Zero-Touch Provisioning

For IT teams deploying via Jamf Pro, Kandji, or Fleet:

1. Push a configuration profile or script that writes `/etc/coffee-bun/bun.yaml`.
2. Run the unattended installation in the onboarding script:
   ```bash
   bun install all
   ```
3. Verify system health at the end of setup:
   ```bash
   bun doctor
   ```

Because `/etc/coffee-bun/bun.yaml` is located at the system level, all newly onboarded developers on that machine inherit the standardized toolchain automatically.

---

## 5. Code-as-Documentation Architecture

The core codebase of coffee-bun is organized into clean, self-documenting `up` modules under [`src/`](../src/):

```text
src/
├── model.up         - Package, group, hooks, diagnostic, and event types
├── registry.up      - All 32 bundled packages across 7 domains + OS filtering
├── yaml_config.up   - Declarative bun.yaml discovery, parsing, and overlay merging
├── shell_cfg.up     - Safe ~/.zshrc / ~/.bashrc hook management
├── exec_env.up      - Cross-platform shell execution & PATH lookup abstraction
├── checker.up       - Version probing, Homebrew outdated JSON, and status inspection
├── installer.up     - Package manager dispatch (brew, apt, dnf, apk, winget, choco)
├── brew_tools.up    - Homebrew status, Brewfile export, Formula generator, and sync
├── doctor.up        - 22-point workstation diagnostics across macOS, Linux, and Windows
├── ui.up            - Half-block ASCII header, check tables, and Vim-driven Tree TUI
├── commands.up      - CLI argument parsing and subcommand dispatch
└── main.up          - Native entrypoint
```

### Adding a New Package in `up` (Contributing via PR)

To add a new tool directly to the built-in registry in `src/registry.up`, add a `Package` specification in `allDefaultPackages()` **and** register its ID in the matching group in `allDefaultGroups()`:

```up
# In allDefaultGroups():
cliIds.push("docker")

# In allDefaultPackages():
p = Package("docker", "Docker CLI", "Pack, ship, and run distributed applications", CAT_CLI_TOOLS, TYPE_BREW_FORMULA)
p.brewName = "docker"
p.aptName = "docker.io"
p.wingetId = "Docker.DockerCLI"
p.binaryName = "docker"
p.checkCmd = "docker --version"
pkgs.push(p)
```

Then validate your catalog and run the end-to-end test suite:

```bash
make validate    # runs `bun validate` to verify IDs, groups, and dependencies
make test        # runs unit + catalog integrity tests
make e2e         # runs real-binary install, upgrade, and PR flow E2E tests
```

No switch statements, hardcoded UI adjustments, or runner plumbing are needed. The checker, installer, updater, Brewfile exporter, table renderer, and interactive TUI automatically pick up the new tool. See [CONTRIBUTING.md](../CONTRIBUTING.md) for the full 4-step PR guide.
