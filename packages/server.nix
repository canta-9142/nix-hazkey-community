{
  lib,
  swiftPackages,
  fetchSwiftPMDeps,
  coreutils,
  makeWrapper,
  util-linux,
  common,
  dictionary,
  llama,
  enableVulkan ? false,
}: let
  llamaRuntime = llama.override {inherit enableVulkan;};
in
  swiftPackages.stdenv.mkDerivation {
    pname = "hazkey-community-server";
    inherit (common) src version;
    sourceRoot = "source/hazkey-server";
    strictDeps = true;

    nativeBuildInputs = [swiftPackages.swift swiftPackages.swiftpm makeWrapper];
    swiftpmDeps = fetchSwiftPMDeps {
      inherit (common) src;
      sourceRoot = "source/hazkey-server";
      hash = "sha256-qPrO1I7RPiogdCV9hAxaQFmLlmHDU6e9KZk0O81vXes=";
    };
    swiftpmFlags = [
      "--traits"
      "ZenzaiSupport"
      "--build-system"
      "native"
      "-Xlinker"
      "-L${llamaRuntime}"
      "-Xlinker"
      "-rpath"
      "-Xlinker"
      "${llamaRuntime}"
    ];

    preBuild = ''
      rm Packages
      mkdir Packages
      ln -s "$swiftpmDeps"/Packages/* Packages/
      converter=Packages/AzooKeyKanaKanjiConverter
      rm "$converter"
      cp -rL --no-preserve=mode "$swiftpmDeps/$converter" "$converter"
      patch --no-backup-if-mismatch -p1 -d "$converter" < patches/0003-fix-standalone-unit-japanese-number.patch
      substitute Sources/hazkey-server/constants.swift.in Sources/hazkey-server/constants.swift \
        --replace-fail '@HAZKEY_SERVER_SYSTEM_RESOURCE_PATH@' '${dictionary}/share' \
        --replace-fail '@HAZKEY_SERVER_SYSTEM_LIBRARY_PATH@' "$out/lib"
    '';

    installPhase = ''
      runHook preInstall
      binPath="$(swiftpmBinPath)"
      install -Dm755 "$binPath/hazkey-server" "$out/lib/hazkey-community/hazkey-community-server"
      shopt -s nullglob
      for bundle in "$binPath"/*.resources; do
        cp -r "$bundle" "$out/lib/hazkey-community/"
      done
      shopt -u nullglob
      ln -s "${llamaRuntime}" "$out/lib/hazkey-community/libllama"
      mkdir -p "$out/bin"
      substitute hazkey-server.sh.in "$out/bin/hazkey-community-server" \
        --replace-fail '@CMAKE_INSTALL_FULL_LIBDIR@' "$out/lib" \
        --replace-fail '/usr/bin/env "$@"' '${coreutils}/bin/env "$@"'
      chmod +x "$out/bin/hazkey-community-server"
      patchShebangs "$out/bin"
      wrapProgram "$out/bin/hazkey-community-server" \
        --prefix PATH : "${lib.makeBinPath [coreutils util-linux]}"
      ${common.installDocumentation "${dictionary}/share/hazkey-community"}
      runHook postInstall
    '';

    meta =
      common.meta
      // {
        description = "Hazkey Community Japanese conversion server";
        mainProgram = "hazkey-community-server";
      };
  }
