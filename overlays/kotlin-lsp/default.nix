{
  lib,
  stdenv,
  fetchurl,
  makeWrapper,
  autoPatchelfHook,
  unzip,
  zlib,
  libx11,
  libxext,
  libxrender,
  libxtst,
  libxi,
  libxkbcommon,
  freetype,
  alsa-lib,
  wayland,
}:
let
  version = "271.2085.0";
  platform =
    {
      x86_64-linux = {
        artifact = "kotlin-server-${version}.tar.gz";
        hash = "sha256-45jnmQJ/QXSeoz+qV0cDB9E9QPkQlhhYx+MK29d4rgg=";
      };
      aarch64-linux = {
        artifact = "kotlin-server-${version}-aarch64.tar.gz";
        hash = "sha256-h3ruYSoX2rSBREZigqZBTsWKtCihC5fH4T7dm2s9yW4=";
      };
      x86_64-darwin = {
        artifact = "kotlin-server-${version}.sit";
        hash = "sha256-aEV6sYJTMePqyFGRt8MnN8vYmThn9anFDf4BLFUJ6Pc=";
      };
      aarch64-darwin = {
        artifact = "kotlin-server-${version}-aarch64.sit";
        hash = "sha256-LSI4j1i+b036eo8YweIxhxFk3KzBbkB1WQKdcjKBa0o=";
      };
    }
    .${stdenv.hostPlatform.system}
      or (throw "kotlin-lsp: unsupported system ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation (
  {
    pname = "kotlin-lsp";
    inherit version;

    src = fetchurl {
      url = "https://download.jetbrains.com/language-server/kotlin-server/${version}/${platform.artifact}";
      inherit (platform) hash;
    };

    dontBuild = true;

    nativeBuildInputs = [
      makeWrapper
    ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [
      autoPatchelfHook
    ]
    ++ lib.optionals stdenv.hostPlatform.isDarwin [
      unzip
    ];

    buildInputs = lib.optionals stdenv.hostPlatform.isLinux [
      stdenv.cc.cc.lib
      zlib
      libx11
      libxext
      libxrender
      libxtst
      libxi
      libxkbcommon
      freetype
      alsa-lib
      wayland
    ];

    sourceRoot = "kotlin-server-${version}";

    installPhase = ''
      runHook preInstall

      mkdir -p $out
      cp -r * $out/
      chmod +x $out/bin/intellij-server
      if [ -d "$out/jbr/bin" ]; then
        find $out/jbr/bin -type f -exec chmod +x {} \;
      fi
      if [ -d "$out/jbr/Contents/Home/bin" ]; then
        find $out/jbr/Contents/Home/bin -type f -exec chmod +x {} \;
      fi
      if [ -d "$out/lib/pty4j" ]; then
        find $out/lib/pty4j -type f -exec chmod +x {} \;
      fi
      makeWrapper $out/bin/intellij-server $out/bin/kotlin-lsp

      runHook postInstall
    '';

    passthru.updateScript = ./update.sh;

    meta = {
      description = "Official Kotlin Language Server from JetBrains";
      maintainers = [ ];
      homepage = "https://github.com/Kotlin/kotlin-lsp";
      platforms = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
      mainProgram = "kotlin-lsp";
    };
  }
  // lib.optionalAttrs stdenv.hostPlatform.isDarwin {
    unpackPhase = ''
      runHook preUnpack

      unzip "$src"

      runHook postUnpack
    '';
  }
)
