## Summary

Describe what changed and why.

## Related Issue

- Closes #

## Type of Change

- [ ] New tool added to catalog (`src/registry.up`)
- [ ] Bug fix
- [ ] Enhancement / new feature
- [ ] Documentation / visual assets / website
- [ ] Refactor / internal cleanup
- [ ] CI / release / packaging
- [ ] Breaking change

## Adding a New Tool? (Catalog PR Checklist)

If this PR adds a tool to Coffee Bun, please verify:

- [ ] Added the `Package` definition in `src/registry.up` (`allDefaultPackages`) with cross-platform manager names (`brewName`, `aptName`, `wingetId`, `chocoName`) and detection (`binaryName` / `checkCmd` / `appPath`)
- [ ] Added the package `id` to the matching group in `src/registry.up` (`allDefaultGroups`) so it appears in the Tree TUI
- [ ] Verified with `make validate` (`bun validate`) — 0 errors
- [ ] Verified dry-run install & upgrade preview (`./bin/bun --dry-run install <id>`)
- [ ] Updated package count / catalog docs if applicable

## Testing and Verification

List the commands executed and observed results:

```bash
up lint src/ tests/
up test --coverage --min-coverage 90 tests/
make e2e
```

- [ ] Added or updated tests covering the change
- [ ] Verified locally with clean build, passing test suite (>= 90% coverage), and `make e2e`
- [ ] If UI or website files changed, verified both Light and Dark themes

## Checklist

- [ ] Changes are scoped to this PR with no unintended files or submodule updates
- [ ] Repository documentation and code comments are written in English
- [ ] User-facing CLI, API, or syntax changes are reflected in docs
