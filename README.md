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
