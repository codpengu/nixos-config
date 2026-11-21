{ lib, pkgs, ... }:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
in
{
  home.packages =
    with pkgs;
    [
      jetbrains.idea
      jetbrains.datagrip
      gh
      git-ignore
      kotlin-lsp
      ktlint
    ]
    ++ lib.optionals isDarwin [
      claude-code
      codex-cli
      ccusage
      copilot-cli
      openspec
      vscode
      zed-editor
      windsurf
    ]
    ++ lib.optionals isLinux [
      # jetbrains.webstorm
      windsurf.fhs
      # antigravity
      # cursor
      claude-code
      codex-cli
      ccusage
      copilot-cli
      openspec
      # jetbrains.idea-community
      vscode.fhs
      zed-editor-fhs
      # gitbutler
    ];
}
