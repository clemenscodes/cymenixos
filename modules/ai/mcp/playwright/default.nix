{
  pkgs,
  lib,
  ...
}: {config, ...}: let
  browsers = pkgs.playwright-driver.browsers;
  wrapper = pkgs.writeShellScriptBin "playwright-mcp" ''
    set -euo pipefail
    output="$HOME/.cache/playwright-mcp/output"
    mkdir -p "$output"
    chrome=( ${browsers}/chromium-*/chrome-linux64/chrome )
    exec ${pkgs.playwright-mcp}/bin/playwright-mcp \
      --browser chromium \
      --executable-path "''${chrome[0]}" \
      --output-dir "$output" \
      "$@"
  '';
in {
  options.modules.ai.mcp.playwright.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Enable Playwright MCP server";
  };
  config = lib.mkIf (config.modules.ai.enable && config.modules.ai.mcp.enable && config.modules.ai.mcp.playwright.enable) {
    modules.ai.mcp.servers.playwright = {
      command = "${wrapper}/bin/playwright-mcp";
      args = ["--isolated"];
    };
  };
}
