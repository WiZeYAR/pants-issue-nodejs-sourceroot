# pants-issue-nodejs-sourceroot

Minimal reproduction for `NoSourceRootError` when a workspace root `package.json` sits at a Pants source root boundary.

## Setup

Requires [Nix](https://nixos.org/) with flakes enabled.

```bash
git clone <repo-url>
cd pants-issue-nodejs-sourceroot
nix develop
```

## Trigger the Bug

```bash
pants generate-lockfiles --resolve=node-default
```

Output:

```
NoSourceRootError: No source root found for `src`.
```

## Expected Behavior

`NoSourceRootError` should not be raised. The command should generate a `package-lock.json` at `src/typescript/package-lock.json`.

## Why It Fails

The workspace root `package.json` is at `src/typescript/`, which is also a Pants source root. `_get_default_resolve_name` passes this directory path to `SourceRootRequest.for_file()`, which calls `PurePath("src/typescript").parent` → `"src"`. Since `"src"` is not a source root, Pants raises `NoSourceRootError`.

## Workaround

Move the workspace root one level below the source root so that `_get_default_resolve_name` receives a path whose parent is a valid source root.

**Before (broken):**

```
src/typescript/           ← source root AND workspace root (conflict)
├── package.json         ← workspace root (name: "node-default", workspaces: ["alit/web"])
├── BUILD                ← package_json()
└── alit/web/
    ├── package.json     ← workspace member
    └── ...
```

**After (works):**

```
src/typescript/           ← source root only
└── alit/                 ← workspace root (one level below source root)
    ├── package.json     ← workspace root (name: "node-default", workspaces: ["web"])
    ├── BUILD            ← package_json()
    └── web/
        ├── package.json ← workspace member
        └── ...
```

The auto-derived resolve name changes from `typescript` (root-relative `src/typescript` stripped to `typescript`) to `alit` (root-relative `src/typescript/alit` stripped to `alit`).

To use a custom resolve name (e.g. `node-alit`), add to `pants.toml`:

```toml
[nodejs.resolves]
"node-alit" = "src/typescript/alit/package-lock.json"

[prettier]
install_from_resolve = "node-alit"
```

Note: `[nodejs].resolves` maps **resolve name → lockfile path**. Pants internally inverts this dict for its lookup logic.

## Relevant Files

| File | Role |
|------|------|
| `pants.toml` | Source root: `src/typescript` |
| `src/typescript/package.json` | Workspace root (`name: "node-default"`) |
| `src/typescript/BUILD` | `package_json()` |
| `src/typescript/alit/web/package.json` | Workspace member (`name: "@alit/web"`) |
| `src/typescript/alit/web/BUILD` | `package_json()` with `node_run_script` / `node_build_script` |
| `src/typescript/alit/web/tsconfig.json` | TypeScript config |
| `src/typescript/alit/web/src/BUILD` | `tsx_sources()` |
