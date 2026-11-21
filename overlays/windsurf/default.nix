{
  lib,
  stdenv,
  pkgs,
  buildVscode,
  fetchurl,
  nixosTests,
  commandLineArgs ? "",
}:
# https://windsurf-stable.codeium.com/api/update/linux-x64/stable/latest
# https://windsurf-next.codeium.com/api/update/linux-x64/stable/latest
(buildVscode {
  inherit commandLineArgs;
  useVSCodeRipgrep = false;

  version = "3.14.30833";
  vscodeVersion = "1.141.2";
  pname = "windsurf";

  executableName = "windsurf";
  sourceExecutableName = "devin-desktop";
  longName = "Devin";
  shortName = "devin-desktop";

  src = fetchurl {
    url = "https://windsurf-stable.codeiumdata.com/linux-x64/stable/a165b2eb0a68542b92a3c89cc68b4700e819a409/Devin-linux-x64-3.14.30833.tar.gz";
    sha256 = "sha256-c1+A+aeFHAQ7ehlZWjlqP5NSYpquOIsa9aqGgGSpPGo=";
    # sha256 = lib.fakeSha256;
  };

  sourceRoot = "Devin";

  tests = nixosTests.vscodium;

  updateScript = "nil";

  meta = with lib; {
    description = "The first agentic IDE, and then some";
  };
}).overrideAttrs
  (oldAttrs: {
    postInstall = (oldAttrs.postInstall or "") + ''
      if [ -e "$out/lib/vscode/devin-desktop" ] && [ ! -e "$out/lib/vscode/windsurf" ]; then
        ln -s devin-desktop "$out/lib/vscode/windsurf"
      fi
    '';

    # Nix ELF fixups break the bundled Devin CLI before it can start ACP.
    preFixup = (oldAttrs.preFixup or "") + ''
      devinCli="$out/lib/vscode/resources/app/extensions/windsurf/devin/bin/devin"
      if [ -f "$devinCli" ]; then
        mv "$devinCli" "$TMPDIR/devin-cli-original"
      fi
    '';

    postPhases = (oldAttrs.postPhases or [ ]) ++ [ "restoreDevinCli" ];
    restoreDevinCli = ''
      if [ -f "$TMPDIR/devin-cli-original" ]; then
        mv "$TMPDIR/devin-cli-original" "$devinCli"
      fi
    '';
  })
