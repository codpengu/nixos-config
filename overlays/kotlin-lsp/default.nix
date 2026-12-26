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
  version = "271.6135.0";
  platform =
    {
      x86_64-linux = {
        artifact = "kotlin-server-${version}.tar.gz";
        hash = "sha256-4EB7WL2UYi2tbOuHUssUa5cP2qEu5uqNNNNqGx+f0I0=";
      };
      aarch64-linux = {
        artifact = "kotlin-server-${version}-aarch64.tar.gz";
        hash = "sha256-J1dT8WnEbFltCcquRIWAd7YlpX4WTd6lJzRBt/14M1M=";
      };
      x86_64-darwin = {
        artifact = "kotlin-server-${version}.sit";
        hash = "sha256-zOeDrA/Flzk8vlC1/JMr5EfOCEFvfhKKuWbVWzv5zF8=";
      };
      aarch64-darwin = {
        artifact = "kotlin-server-${version}-aarch64.sit";
        hash = "sha256-EikjAIhtnHlrf6ha6/nSCtSIF3d/XiNsKH8KO7CSy54=";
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
