{
  lib,
  buildNpmPackage,
  fetchurl,
  nodejs_22,
  jq,
  makeWrapper,
}:
buildNpmPackage {
  pname = "mcp-remote";
  version = "0.19.1";

  # The registry tarball ships the tsup bundle in dist/, so only the three
  # runtime dependencies are needed.
  src = fetchurl {
    url = "https://registry.npmjs.org/mcp-remote/-/mcp-remote-0.19.1.tgz";
    hash = "sha256-2pC7iYvMeozJZbfNFvNgz9vSqJAt5auUYkQWso6nq90=";
  };

  # package-lock.json was generated from package.json without devDependencies
  postPatch = ''
    ${jq}/bin/jq 'del(.devDependencies, .scripts)' package.json > package.json.new
    mv package.json.new package.json
    cp ${./package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-a+xiZnjiVr+Z+7+C7vJAJZdKovrQxcwuXNec4dk7eig=";
  nodejs = nodejs_22;
  dontNpmBuild = true;

  nativeBuildInputs = [makeWrapper];

  installPhase = ''
    mkdir -p $out/bin $out/lib/mcp-remote
    cp -r dist package.json node_modules $out/lib/mcp-remote/
    makeWrapper ${nodejs_22}/bin/node $out/bin/mcp-remote \
      --add-flags "$out/lib/mcp-remote/dist/proxy.js"
  '';

  meta = {
    description = "stdio bridge to remote MCP servers with OAuth";
    homepage = "https://github.com/geelen/mcp-remote";
    license = lib.licenses.mit;
    mainProgram = "mcp-remote";
  };
}
