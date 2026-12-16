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
  <strong>A friendly, automated cross-platform workstation setup and maintenance tool</strong>
</p>

<p align="center">
  <a href="https://github.com/KennethanCeyer/coffee-bun/actions"><img src="https://github.com/KennethanCeyer/coffee-bun/actions/workflows/ci.yml/badge.svg" alt="CI Status"></a>
  <a href="https://github.com/KennethanCeyer/coffee-bun/releases"><img src="https://img.shields.io/github/v/release/KennethanCeyer/coffee-bun?style=flat&label=release&labelColor=222222&color=555555" alt="Release"></a>
  <a href="https://uplang.dev"><img src="https://img.shields.io/badge/Built%20with-up-101216?style=flat" alt="Built with up"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue.svg" alt="License"></a>
</p>

Setting up a fresh workstation should feel like stepping away for a hot coffee and a warm bun — not hunting down Nerd Fonts, shell plugins, language runtimes, and broken `PATH` links by hand. **Coffee Bun** (`bun` / `coffee-bun`) bundles your developer toolchain, shell environment, and diagnostics into a single native binary for **macOS**, **Linux / WSL**, and **Windows**.

## Installation

Both `bun` and `coffee-bun` are installed onto your `PATH`.

### Homebrew (macOS & Linux)

```bash
brew tap KennethanCeyer/coffee-bun https://github.com/KennethanCeyer/coffee-bun
brew install coffee-bun
```

### macOS, Linux & WSL (One-Line Install)

Downloads the SHA-256 verified prebuilt binary into `~/.local/bin`:

```bash
curl -fsSL https://raw.githubusercontent.com/KennethanCeyer/coffee-bun/main/install.sh | bash
```

### Windows (PowerShell)

Downloads the SHA-256 verified Windows archive into `%USERPROFILE%\.local\bin` and updates User `PATH`:

```powershell
irm https://raw.githubusercontent.com/KennethanCeyer/coffee-bun/main/install.ps1 | iex
```

<details>
<summary>Build from source</summary>

Requires the [`up`](https://uplang.dev/install) compiler:

```bash
git clone https://github.com/KennethanCeyer/coffee-bun.git
cd coffee-bun
make install
```

</details>

## Quick Start

Launch the interactive tree UI to inspect what is installed, outdated, or missing and toggle packages with Vim keys (`j`/`k`, `Space`, `m` for missing, `u` for updates, `?` for help):

```bash
bun
```

Or run non-interactive commands directly in scripts and dotfiles:

```bash
bun check                        # inspect installed versions and available updates
bun install all                  # install all missing tools
bun install terminal cli         # install specific categories
bun install vim-runtime zoxide   # install specific packages by name
bun update                       # update packages, casks, OMZ, and plugins concurrently
bun doctor                       # run full workstation health diagnostics
```

### Homebrew Integration (`bun brew`)

```bash
bun brew status                  # check Homebrew health and outdated formulae
bun brew brewfile --write ./Brewfile
bun brew sync                    # install missing Homebrew formulae and casks
```

## Features

- **Concurrent probing & installs:** Checks tool versions and runs independent installs concurrently with live progress output.
- **Interactive Vim-friendly TUI:** Foldable categories (`h`/`l`, `o`/`c`), viewport jumps (`g`/`G`, `H`/`M`/`L`), and keyboard-accessible action bar (`Tab`).
- **Guided prerequisite watcher:** When sudo or a manual step is needed, explains why, shows the exact command, and resumes automatically once done.
- **Cross-platform:** Uses Homebrew on macOS, `apt`/`dnf`/`apk`/Linuxbrew on Linux & WSL, and `winget`/Chocolatey on Windows.
- **Team customization (`bun.yaml`):** Add internal CLIs, VPN profiles, presets, and hooks declaratively via `bun.yaml` or `--config ./team-bun.yaml` — see the [Customization & Enterprise Guide](./docs/CUSTOMIZATION.md).

<details>
<summary>What's bundled (32 tools across 7 categories)</summary>

| Category | Included Tools |
| :--- | :--- |
| **System & Toolchains** | Xcode CLI Tools (macOS), Homebrew (macOS), Git |
| **Terminal & Shell** | iTerm2 (macOS), MesloLGS NF Font, Brogrammer Theme, Oh My Zsh, Powerlevel10k, `zsh-autosuggestions`, `zsh-syntax-highlighting` |
| **Cloud & DevOps** | AWS CLI, Google Cloud SDK (`gcloud`), Azure CLI (`az`) |
| **Editors & Vim** | Ultimate Vim Runtime (`amix/vimrc`), Visual Studio Code + `code` CLI |
| **Languages** | Go, Python 3, Java (OpenJDK), GCC / Clang, Node.js |
| **Modern CLIs** | `zoxide`, `htop`, `fzf`, `ripgrep`, `eza`, `tree`, `jq`, `bat` |
| **Essential Apps** | Google Chrome (+ default browser option on macOS) |

</details>

## License

Released under the [MIT License](./LICENSE).
