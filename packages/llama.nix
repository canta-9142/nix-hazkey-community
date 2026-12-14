{
  lib,
  stdenv,
  dpkg,
  autoPatchelfHook,
  addDriverRunpath,
  vulkan-loader,
  common,
  deb,
  multiarch,
  enableVulkan ? false,
}:
stdenv.mkDerivation {
  pname = "hazkey-community-libllama";
  inherit (common) version;
  src = deb;
  nativeBuildInputs = [dpkg autoPatchelfHook] ++ lib.optional enableVulkan addDriverRunpath;
  buildInputs = [stdenv.cc.cc.lib] ++ lib.optional enableVulkan vulkan-loader;
  unpackPhase = "dpkg-deb -x \"$src\" .";
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    cp -r "usr/lib/${multiarch}/hazkey-community/libllama" "$out"
    ${lib.optionalString (!enableVulkan) ''rm "$out/backends/libggml-vulkan.so"''}
    ${common.installDocumentation "usr/share/hazkey-community"}
    runHook postInstall
  '';
  postFixup = lib.optionalString enableVulkan ''
    addDriverRunpath "$out/backends/libggml-vulkan.so"
  '';
  meta = common.meta // {description = "Hazkey Community llama.cpp runtime";};
}
