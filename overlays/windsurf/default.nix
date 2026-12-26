{
  lib,
  stdenv,
  pkgs,
  buildVscode,
  fetchurl,
  nixosTests,
  commandLineArgs ? "",
}:
let
  inherit (stdenv.hostPlatform) isDarwin isLinux;
in
# https://windsurf-stable.codeium.com/api/update/linux-x64/stable/latest
# https://windsurf-stable.codeium.com/api/update/darwin-arm64/stable/latest
# https://windsurf-next.codeium.com/api/update/linux-x64/stable/latest
(buildVscode {
  inherit commandLineArgs;
  useVSCodeRipgrep = isDarwin;

  version = "3.18.13";
  vscodeVersion = "1.149.1";
  pname = "windsurf";

  executableName = if isDarwin then "devin-desktop" else "windsurf";
  sourceExecutableName = "devin-desktop";
  longName = if isDarwin then "Devin Desktop" else "Devin";
  shortName = "devin-desktop";

  src = fetchurl (
    if isDarwin then
      {
        url = "https://windsurf-stable.codeiumdata.com/darwin-arm64/stable/ff4183aacc5a3ecc18c8e9f9a1e94136878b822a-960dfbb97cdd712c2dc19fc0635548f3/Devin-darwin-arm64-3.18.13.zip";
        sha256 = "sha256-3GcpwySN+axvn2G7ZxEy6bJEN/GAZ+59pTaN36YKfL4=";
      }
    else
      {
        url = "https://windsurf-stable.codeiumdata.com/linux-x64/stable/ff4183aacc5a3ecc18c8e9f9a1e94136878b822a-960dfbb97cdd712c2dc19fc0635548f3/Devin-linux-x64-3.18.13.tar.gz";
        sha256 = "sha256-ihWs/Q6S0VY2MmLKwN97NDVPVzYE5TNhKs1n9ZpG7Lk=";
        # sha256 = lib.fakeSha256;
      }
  );

  sourceRoot = if isDarwin then "Devin.app" else "Devin";

  tests = nixosTests.vscodium;

  updateScript = "nil";

  meta = with lib; {
    description = "The first agentic IDE, and then some";
  };
}).overrideAttrs
  (oldAttrs: {
    # Editing the .app bundle invalidates its signature and prevents
    # launching on macOS Ventura+ (same as nixpkgs' devin-desktop).
    dontFixup = isDarwin;

    postInstall =
      (oldAttrs.postInstall or "")
      + lib.optionalString isLinux ''
        if [ -e "$out/lib/vscode/devin-desktop" ] && [ ! -e "$out/lib/vscode/windsurf" ]; then
          ln -s devin-desktop "$out/lib/vscode/windsurf"
        fi
      '';

    # Nix ELF fixups break the bundled Devin CLI before it can start ACP.
    preFixup =
      (oldAttrs.preFixup or "")
      + lib.optionalString isLinux ''
        devinCli="$out/lib/vscode/resources/app/extensions/windsurf/devin/bin/devin"
        if [ -f "$devinCli" ]; then
          mv "$devinCli" "$TMPDIR/devin-cli-original"
        fi
      '';

    postPhases = (oldAttrs.postPhases or [ ]) ++ lib.optionals isLinux [ "restoreDevinCli" ];
    restoreDevinCli = lib.optionalString isLinux ''
      if [ -f "$TMPDIR/devin-cli-original" ]; then
        mv "$TMPDIR/devin-cli-original" "$devinCli"
      fi
    '';
  })
