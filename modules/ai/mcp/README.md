# MCP servers

Most packages come from the tarball of the npm registry, which contains the finished build, so
`dontNpmBuild` is set and dangling symlinks are removed before the check of nixpkgs finds them.
Where upstream has no `package-lock.json`, a generated one is beside the package.

- `docker`: the installation script of esbuild downloads a binary, so no script runs, and `tsc`
  builds the package. Its `package.json` names no program, so the build wraps the entry point.
- `lokka`: without the credentials of an app registration in Azure, Lokka asks for a login in the
  browser.
- `ms365`: the logger writes below `$HOME/.cache`, since the store is read only.
- `nx`: the package is a single file without dependencies.
- `playwright`: the browsers are in the store, which is read only. By default the server looks for
  the channel `chrome-for-testing`, which the store does not contain, and creates its profile beside
  the browsers. The wrapper names the Chromium of the store and a profile below the cache.
- `postgres`: the pool waits only a few seconds for a connection, so the server starts even while
  the database is unreachable and Claude Code does not give up on it. The package pins an older
  `pglast` than nixpkgs has, and the newer one is compatible.
- `prisma`: the server is the request `prisma mcp` of the Prisma CLI.
- `redis`: the build compiles TypeScript.
