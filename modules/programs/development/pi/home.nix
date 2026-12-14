{ lib, pkgs, ... }:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  mcpConfig = {
    "$schema" = "https://pi.dev/schemas/mcp.schema.json";
    mcpServers = {
      ghidra = {
        type = "stdio";
        command = "/opt/homebrew/bin/uv";
        args = [
          "run"
          "--directory"
          "/Users/qverkk/Documents/dev/ghidra-mcp"
          "bridge-mcp-ghidra"
          "--transport"
          "stdio"
        ];
        env = {
          GHIDRA_MCP_URL = "http://127.0.0.1:8089";
          GHIDRA_MCP_ALLOW_SCRIPTS = "1";
        };
        description = "Reverse engineering with a running Ghidra instance: disassembly, decompilation, symbols, memory, debugging.";
      };
      rs3-wiki = {
        type = "stdio";
        command = "/Users/qverkk/Documents/dev/rs3/wiki/rs3wiki/.venv/bin/python";
        args = [ "/Users/qverkk/Documents/dev/rs3/wiki/rs3wiki/wiki_mcp.py" ];
        description = "Offline RuneScape 3 wiki: search and read articles, NPC/quest transcripts, Lua modules, templates, exchange data.";
      };
    };
  };
in
{
  home.packages = [ pkgs.pi-coding-agent ];

  # Machine-specific server paths (homebrew uv, ~/Documents/dev checkouts) - macOS only.
  # pi's default "codemode" exposure keeps tool schemas out of the model context;
  # the model reaches them through codemode scripts on demand.
  home.file.".pi/agent/mcp.json" = lib.mkIf isDarwin {
    text = builtins.toJSON mcpConfig;
  };
}
