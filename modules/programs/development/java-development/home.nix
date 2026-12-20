{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
  cfg = config.development;
in
{
  options.development = {
    intellij.enable = lib.mkEnableOption "IntelliJ IDEA";
    datagrip.enable = lib.mkEnableOption "DataGrip";
  };

  config.home.packages =
    with pkgs;
    [
      gh
      git-ignore
      kotlin-lsp
      ktlint
    ]
    ++ lib.optional cfg.intellij.enable intellij-idea
    ++ lib.optional cfg.datagrip.enable datagrip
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
