<pre align="center">
      ▄▄██████▄▄         ▄▀▀▀ ▄▀▀▄ █▀▀▀ █▀▀▀ █▀▀▀ █▀▀▀
   ▄██▀▀▀▀▀▀▀▀▀▀██▄      █    █  █ █▀▀  █▀▀  █▀▀  █▀▀ 
  ██▀ ▄▄██████▄▄ ▀██     ▀▄▄▄ ▀▄▄▀ ▀    ▀    ▀▄▄▄ ▀▄▄▄
 ██▀ ██▀▀▀▀▀▀▀▀██ ▀██    █▀▀▄ █  █ █▄ █
▄██▄▄████████████▄▄██▄   █▀▀▄ █  █ █ ▀█
 ▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀    ▀▀▀   ▀▀  ▀  ▀
</pre>

<h1 align="center">Coffee Bun</h1>

<p align="center">
  <strong>Set up, upgrade, and diagnose your entire developer workstation with one native command</strong>
</p>

<p align="center">
  <a href="https://github.com/KennethanCeyer/coffee-bun/actions"><img src="https://github.com/KennethanCeyer/coffee-bun/actions/workflows/ci.yml/badge.svg" alt="CI Status"></a>
  <a href="https://github.com/KennethanCeyer/coffee-bun/releases"><img src="https://img.shields.io/github/v/release/KennethanCeyer/coffee-bun?style=flat&label=release&labelColor=222222&color=555555" alt="Release"></a>
  <a href="https://coffee-bun.uplang.dev"><img src="https://img.shields.io/badge/Docs-coffee--bun.uplang.dev-1f6feb?style=flat" alt="Documentation"></a>
  <a href="https://uplang.dev"><img src="https://img.shields.io/badge/Built%20with-up-101216?style=flat" alt="Built with up"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue.svg" alt="License"></a>
</p>

<p align="center">
  <img src="./docs/assets/tui-preview.svg" alt="Coffee Bun Interactive Tree TUI Preview" width="840" />
</p>

**Coffee Bun** (`bun` / `coffee-bun`) is a single native binary for **macOS**, **Linux / WSL**, and **Windows** that audits what is installed, installs missing tools (with automatic dependency resolution), upgrades everything in one shot, and verifies your workstation health with a 22-point doctor check.

---

## 1. Install Coffee Bun (30 Seconds)

Both `bun` and `coffee-bun` are installed onto your `PATH` (SHA-256 verified, zero runtime dependencies):

| Platform | One-Line Command |
| :--- | :--- |
| **Homebrew** (macOS & Linux) | `brew tap KennethanCeyer/coffee-bun https://github.com/KennethanCeyer/coffee-bun && brew install coffee-bun` |
| **macOS / Linux / WSL** | `curl -fsSL https://raw.githubusercontent.com/KennethanCeyer/coffee-bun/main/install.sh \| bash` |
| **Windows** (PowerShell) | `irm https://raw.githubusercontent.com/KennethanCeyer/coffee-bun/main/install.ps1 \| iex` |

<details>
<summary>Or build from source (requires the <code>up</code> compiler)</summary>

```bash
git clone https://github.com/KennethanCeyer/coffee-bun.git
cd coffee-bun
make install
```

</details>

---

## 2. How It Works (Install, Upgrade & Verify)

<p align="center">
  <img src="./docs/assets/workflow-lifecycle.svg" alt="Coffee Bun Workstation Lifecycle: Check, Install, Upgrade, Doctor" width="880" />
</p>

### Interactive Mode (Recommended for First Setup)

Just run `bun` with no arguments to open the Vim-friendly foldable Tree TUI:

```bash
bun
```

- Move with `j`/`k` (or arrows), fold categories with `h`/`l` (`o`/`c` all), toggle items with `Space`
- Quick-select missing & outdated (`m`), updates only (`u`), or inspect all shortcuts (`?`)
- Press `Tab` -> `Enter` on `[ Start Install > ]`

### Everyday CLI Commands (Scripts, Dotfiles & CI)

| Command | What It Does |
| :--- | :--- |
| `bun check` | Inspect installed versions, `[UPD]` outdated diffs, and `[MISS]` tools |
| `bun list` | List all supported tools grouped by category with OS & manager mappings |
| `bun install all` | Install every missing tool supported on your current OS |
| `bun install terminal cli` | Install one or more categories (`system`, `terminal`, `cloud`, `vim`, `languages`, `cli`, `apps`) |
| `bun install powerlevel10k zoxide` | Install specific tools by ID (automatically installs missing dependencies like `oh-my-zsh` first) |
| `bun --dry-run install cli` | Preview exact commands that will run **without making any changes** |
| `bun upgrade` *(or `bun update`)* | Upgrade all installed packages (Homebrew, `apt`/`dnf`/`apk`, `winget`/`choco`) and `git pull` OMZ/P10k/Vim plugins |
| `bun upgrade zoxide ripgrep` | Upgrade only specific packages or categories |
| `bun doctor` | Run 22-point diagnostics across OS, UTF-8 locale, PATH, Git, SSH, fonts, and runtimes |
| `bun validate` | Validate catalog & `bun.yaml` integrity (IDs, groups, dependencies, OS tags) |

### Homebrew Power Tools (`bun brew`)

```bash
bun brew status                        # check Homebrew version, prefix, formula/cask & outdated counts
bun brew brewfile --write ./Brewfile   # export a portable Brewfile (including bun.yaml tools)
bun brew sync                          # install any missing Homebrew formulae & casks
```

---

## 3. Customize for Your Team (`bun.yaml`)

Add internal CLIs, corporate VPN profiles, custom groups, and `pre_install` / `post_install` hooks without modifying source code:

```bash
bun -C ./team-bun.yaml validate           # verify your YAML schema & dependencies
bun -C ./team-bun.yaml --dry-run install  # preview planned commands safely
bun -C ./team-bun.yaml install all        # provision the team stack
```

Read the full [Customization & Enterprise MDM Guide](./docs/CUSTOMIZATION.md) (with 4-layer precedence diagrams and Jamf/Kandji/Fleet recipes).

---

## 4. Want to Add a New Tool? (PR & Issue Flow)

<p align="center">
  <img src="./docs/assets/pr-tool-flow.svg" alt="How to Contribute a New Tool via Pull Request" width="880" />
</p>

- **No coding needed:** Open a [Request a New Tool Issue](https://github.com/KennethanCeyer/coffee-bun/issues/new?template=add_tool.yml) and tell us what tool you'd like bundled.
- **Open a ~5-minute PR:** Add one package entry in [`src/registry.up`](./src/registry.up), run `make validate && make e2e`, and submit a PR — see [CONTRIBUTING.md](./CONTRIBUTING.md) for a step-by-step walkthrough.

---

## 5. What's Bundled (32 Tools Across 7 Categories)

<details>
<summary>Click to browse all 32 built-in tools (or run <code>bun list</code> in your terminal)</summary>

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

---

## License

Released under the [MIT License](./LICENSE).
