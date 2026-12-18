<p align="center">
  <img src="./docs/assets/logo_dark.svg#gh-dark-mode-only" width="76" alt="coffee-bun logo" />
  <img src="./docs/assets/logo_light.svg#gh-light-mode-only" width="76" alt="coffee-bun logo" />
</p>

<h1 align="center">coffee-bun</h1>

<p align="center">
  Set up, upgrade, and diagnose your developer workstation across macOS, Linux, WSL, and Windows from one native binary.
</p>

<p align="center">
  <a href="https://github.com/KennethanCeyer/coffee-bun/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/KennethanCeyer/coffee-bun/ci.yml?branch=main&style=flat&label=CI&labelColor=222222" alt="CI" /></a>
  <a href="https://github.com/KennethanCeyer/coffee-bun/releases"><img src="https://img.shields.io/github/v/release/KennethanCeyer/coffee-bun?style=flat&label=release&labelColor=222222&color=555555" alt="Release" /></a>
  <a href="./LICENSE"><img src="https://img.shields.io/github/license/KennethanCeyer/coffee-bun?style=flat&label=license&labelColor=222222&color=555555" alt="License" /></a>
  <a href="https://coffee-bun.uplang.dev"><img src="https://img.shields.io/badge/docs-coffee--bun.uplang.dev-555555?style=flat&labelColor=222222" alt="Docs" /></a>
  <a href="https://uplang.dev"><img src="https://img.shields.io/badge/built%20with-up-555555?style=flat&labelColor=222222" alt="Built with up" /></a>
</p>

<p align="center">
  <img src="./docs/assets/demo_dark.svg#gh-dark-mode-only" width="760" alt="coffee-bun CLI demo" />
  <img src="./docs/assets/demo_light.svg#gh-light-mode-only" width="760" alt="coffee-bun CLI demo" />
</p>

`coffee-bun` (`bun`) audits installed developer tools, installs missing packages with automatic dependency ordering, upgrades package managers and Git frameworks together, and verifies workstation health across 22 diagnostic checks.

## Install

Both `bun` and `coffee-bun` are installed onto your `PATH` from SHA-256 verified prebuilt release archives with zero runtime dependencies.

| Platform | Command |
| :--- | :--- |
| **macOS / Linux / WSL** | `curl -fsSL https://raw.githubusercontent.com/KennethanCeyer/coffee-bun/main/install.sh \| bash` |
| **Homebrew** (macOS & Linux) | `brew tap KennethanCeyer/coffee-bun https://github.com/KennethanCeyer/coffee-bun && brew install coffee-bun` |
| **Windows** (PowerShell) | `irm https://raw.githubusercontent.com/KennethanCeyer/coffee-bun/main/install.ps1 \| iex` |

<details>
<summary>Build from source (requires the up compiler)</summary>

```bash
git clone https://github.com/KennethanCeyer/coffee-bun.git
cd coffee-bun
make install
```

</details>

## Quick Start

### Interactive Tree TUI

Run `bun` with no arguments to open the foldable Vim-friendly Tree TUI:

```bash
bun
```

- Move with `j` / `k` (or arrow keys), fold categories with `h` / `l` (`o` / `c` all), toggle items with `Space`
- Select missing and outdated (`m`), updates only (`u`), or view all shortcuts (`?`)
- Press `Tab` then `Enter` on `[ Start Install > ]`

<p align="center">
  <img src="./docs/assets/tui_dark.svg#gh-dark-mode-only" width="760" alt="coffee-bun interactive Tree TUI" />
  <img src="./docs/assets/tui_light.svg#gh-light-mode-only" width="760" alt="coffee-bun interactive Tree TUI" />
</p>

### Everyday CLI Commands

| Command | Description |
| :--- | :--- |
| `bun check` | Inspect installed versions, `[UPD]` outdated diffs, and `[MISS]` tools (`--missing`, `--outdated`, `--json`) |
| `bun list` | List all supported tools grouped by category with OS and package manager mappings |
| `bun install all` | Install every missing tool supported on the current OS |
| `bun install terminal cli` | Install one or more categories (`system`, `terminal`, `cloud`, `vim`, `languages`, `cli`, `apps`) |
| `bun install powerlevel10k zoxide` | Install specific tools by ID (automatically installs missing prerequisites like `oh-my-zsh` first) |
| `bun --dry-run install cli` | Preview exact commands without modifying your workstation |
| `bun upgrade` (or `bun update`) | Upgrade installed packages (Homebrew, `apt`, `dnf`, `apk`, `winget`, `choco`) and Git plugins (`--outdated` for outdated only) |
| `bun upgrade zoxide ripgrep` | Upgrade specific tools or categories |
| `bun doctor` | Run 22 health checks across OS, UTF-8 locale, PATH, Git, SSH, fonts, and runtimes (`--strict`, `--offline`, `--json`) |
| `bun init` | Scaffold a starter `bun.yaml` manifest in the current directory |
| `bun validate` | Validate catalog and `bun.yaml` integrity (IDs, Tree TUI groups, dependencies, OS tags) |

<details>
<summary>See real bun doctor output</summary>

<p align="center">
  <img src="./docs/assets/doctor_dark.svg#gh-dark-mode-only" width="760" alt="bun doctor output" />
  <img src="./docs/assets/doctor_light.svg#gh-light-mode-only" width="760" alt="bun doctor output" />
</p>

</details>

### Homebrew Tools (`bun brew`)

```bash
bun brew status                        # check Homebrew version, prefix, formula/cask and outdated counts
bun brew brewfile --write ./Brewfile   # export a portable Brewfile (including bun.yaml tools)
bun brew sync                          # install any missing Homebrew formulae and casks
```

## Team Customization (`bun.yaml`)

Add internal CLIs, corporate VPN profiles, custom groups, and `pre_install` / `post_install` hooks without modifying source code:

```bash
bun init                                  # generate a starter bun.yaml
bun -C ./team-bun.yaml validate           # verify schema, groups, and dependencies
bun -C ./team-bun.yaml --dry-run install  # preview planned commands safely
bun -C ./team-bun.yaml install all        # provision the team stack
```

See the [Customization & Enterprise MDM Guide](./docs/CUSTOMIZATION.md) for the full YAML schema, 4 layer configuration precedence, and Jamf, Kandji, and Fleet onboarding recipes.

## Adding a New Tool

- **Request without coding:** Open a [Request a New Tool Issue](https://github.com/KennethanCeyer/coffee-bun/issues/new?template=add_tool.yml).
- **Contribute via Pull Request:** Prototype with `bun.yaml`, add one `Package` entry in [`src/registry.up`](./src/registry.up), and validate with `bun validate`. See [CONTRIBUTING.md](./CONTRIBUTING.md) for the complete walkthrough.

<p align="center">
  <img src="./docs/assets/pr_flow_dark.svg#gh-dark-mode-only" width="760" alt="Validating and dry-running a custom tool with bun.yaml" />
  <img src="./docs/assets/pr_flow_light.svg#gh-light-mode-only" width="760" alt="Validating and dry-running a custom tool with bun.yaml" />
</p>

## Bundled Catalog (35 Definitions Across 7 Categories)

<details>
<summary>Browse built-in categories (or run <code>bun list</code>)</summary>

| Category | Alias | Included Tools |
| :--- | :--- | :--- |
| **System & Toolchains** | `system` | Xcode CLI Tools (macOS), Build Essential (Linux), Homebrew, `winget` (Windows), Git |
| **Terminal & Shell** | `terminal` | iTerm2 (macOS), Windows Terminal, MesloLGS NF Font, iTerm2 Font Config, Brogrammer Theme, Oh My Zsh, Powerlevel10k, `zsh-autosuggestions`, `zsh-syntax-highlighting` |
| **Cloud & DevOps CLIs** | `cloud` | AWS CLI, Google Cloud SDK (`gcloud`), Azure CLI (`az`) |
| **Editors & Vim Runtime** | `vim` | Ultimate Vim Runtime (`amix/vimrc`), Visual Studio Code, `code` CLI PATH symlink |
| **Compilers & Languages** | `languages` | Go, Python 3, Java (OpenJDK), GCC / Clang, Node.js |
| **Modern CLI Utilities** | `cli` | `zoxide`, `htop`, `fzf`, `ripgrep`, `eza`, `tree`, `jq`, `bat` |
| **Essential Desktop Apps** | `apps` | Google Chrome, Set Chrome as Default (macOS) |

</details>

## License

Released under the [MIT License](./LICENSE).
