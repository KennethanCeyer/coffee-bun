# Contributing to Coffee Bun

Thanks for wanting to improve Coffee Bun or add a new developer tool to the catalog!

<p align="center">
  <img src="./docs/assets/pr_flow_dark.svg#gh-dark-mode-only" width="760" alt="Validating and dry-running a custom tool with bun.yaml" />
  <img src="./docs/assets/pr_flow_light.svg#gh-light-mode-only" width="760" alt="Validating and dry-running a custom tool with bun.yaml" />
</p>

---

## Choose Your Path

| Goal | Best Path | Time |
| :--- | :--- | :--- |
| **Use a tool right now for yourself or your team** | Drop it into a local [`bun.yaml`](./docs/CUSTOMIZATION.md) (no fork or compiler needed) | ~1 min |
| **Suggest a tool without writing code** | Open a [Request a New Tool Issue](https://github.com/KennethanCeyer/coffee-bun/issues/new?template=add_tool.yml) | ~2 min |
| **Add a tool to the built-in catalog for everyone** | Follow the 4-step Pull Request guide below | ~5 min |

---

## Adding a New Tool via Pull Request (4 Steps)

Adding a built-in tool requires editing **only one source file** (`src/registry.up`). The interactive Tree TUI, `bun check`, `bun install`, `bun upgrade`, `bun list`, `bun doctor`, and `bun brew brewfile` pick it up automatically.

### Step 1: Prototype and Verify with `bun.yaml` (Optional but Fast)

Before touching `src/registry.up`, you can test your package definition immediately against any installed `bun` binary:

```yaml
# my-new-tool.yaml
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
    choco_name: "lazygit"
    binary_name: "lazygit"
    check_cmd: "lazygit --version"
```

Run validation and dry-run preview:

```bash
bun -C my-new-tool.yaml validate
bun -C my-new-tool.yaml check
bun -C my-new-tool.yaml --dry-run install lazygit
bun -C my-new-tool.yaml --dry-run upgrade lazygit
```

### Step 2: Add the Package to `src/registry.up`

Open [`src/registry.up`](./src/registry.up) and make two small edits:

1. **Register the ID in `allDefaultGroups()`** under the matching category so the tool appears in the Tree TUI:

```up
    cliIds.push("lazygit")
```

2. **Add the `Package` definition in `allDefaultPackages()`**:

```up
    pkgs.push(makePkg(
        "lazygit",                               # id (lowercase kebab-case)
        "Lazygit",                               # display name
        "Simple terminal UI for git commands",   # concise description
        CAT_CLI_TOOLS,                           # category constant
        TYPE_BREW_FORMULA,                       # package type
        "lazygit",                               # macOS / Linuxbrew formula or cask
        "lazygit",                               # Linux apt / dnf / apk package
        "JesseDuffield.lazygit",                 # Windows winget ID
        "lazygit",                               # Windows Chocolatey name
        "lazygit"                                # binary checked on PATH
    ))
```

<details>
<summary>Tips for OS-specific tools, GUI casks, dependencies, and Git repositories</summary>

- **macOS-only or Linux-only tool:** restrict platforms with `p.supportedOs.push("darwin")` or `p.supportedOs.push("linux")`.
- **macOS GUI app (cask):** set `p.isCask = true` and `p.appPath = "/Applications/MyApp.app"`.
- **Depends on another tool:** set `p.dependencies.push("oh-my-zsh")` so `bun install <id>` automatically installs missing prerequisites first.
- **Git repository tool:** use `TYPE_GIT_REPO`, set `p.gitUrl` and `p.installPath`. `bun upgrade` will automatically run `git pull --ff-only`.
- **Custom version probe:** set `p.checkCmd = "mytool --version"`. Homebrew outdated correlation still works when `brewName` is also set.

</details>

### Step 3: Validate & Run Tests Locally

Coffee Bun ships with built-in catalog validation and an isolated real-binary end-to-end test suite:

```bash
# 1. Lint all up source & test files
up lint src/ tests/

# 2. Validate catalog integrity (IDs, Tree TUI groups, dependencies, OS tags, detection & install specs)
make validate

# 3. Preview install/upgrade commands across platforms without modifying your machine
./bin/bun --os darwin --dry-run install lazygit
./bin/bun --os linux  --dry-run install lazygit
./bin/bun --os windows --dry-run install lazygit

# 4. Run full unit & coverage gate (>= 90% required)
up test --coverage --min-coverage 90 tests/

# 5. Run real-binary end-to-end functional tests (install, upgrade, hooks, PR flow)
make e2e
```

### Step 4: Open Your Pull Request

Push your branch and open a Pull Request against `main`. The PR template includes a short catalog checklist, and GitHub Actions will automatically verify:

- `up lint src/ tests/` (0 issues)
- `up test --coverage --min-coverage 90` (including catalog integrity checks)
- `bun validate` (catches duplicate IDs, missing group entries, invalid OS tags, broken dependencies)
- `tests/e2e_functional_test.sh` (real compiled binary install/upgrade/PR tests)
- 3-OS install verification across Linux, macOS (Apple Silicon & Intel), and Windows PowerShell

---

## Development Setup

To build Coffee Bun from source, install the [`up` compiler](https://uplang.dev/install):

```bash
git clone https://github.com/KennethanCeyer/coffee-bun.git
cd coffee-bun
make build        # compiles bin/bun and bin/coffee-bun
make test         # runs unit & catalog tests
make e2e          # runs real-binary E2E functional tests
make validate     # validates catalog integrity
```
