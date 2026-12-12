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

  version = "3.17.16";
  vscodeVersion = "1.141.2";
  pname = "windsurf";

  executableName = if isDarwin then "devin-desktop" else "windsurf";
  sourceExecutableName = "devin-desktop";
  longName = if isDarwin then "Devin Desktop" else "Devin";
  shortName = "devin-desktop";

  src = fetchurl (
    if isDarwin then
      {
        url = "https://windsurf-stable.codeiumdata.com/darwin-arm64/stable/fd34b432f577cc995a45a16b9f07301b287dc589-85bd78dac1e79767c875ecd73340fe2a/Devin-darwin-arm64-3.17.16.zip";
        sha256 = "sha256-L1Aj6TfbFdrVxaNqpqmrhpCar1MAV3yX3uyU70QjGrI=";
      }
    else
      {
        url = "https://windsurf-stable.codeiumdata.com/linux-x64/stable/fd34b432f577cc995a45a16b9f07301b287dc589-85bd78dac1e79767c875ecd73340fe2a/Devin-linux-x64-3.17.16.tar.gz";
        sha256 = "sha256-E7/lJfbe1MV20v/k1fZpU4aBUy7fETzZeOyLxdopxvo=";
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
