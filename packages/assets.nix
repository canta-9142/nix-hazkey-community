{
  stdenvNoCC,
  dpkg,
  common,
  deb,
}:
stdenvNoCC.mkDerivation {
  pname = "hazkey-community-dictionary";
  inherit (common) version;
  src = deb;
  nativeBuildInputs = [dpkg];
  unpackPhase = "dpkg-deb -x \"$src\" .";
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share"
    cp -r usr/share/hazkey-community usr/share/icons "$out/share/"
    ${common.installDocumentation "usr/share/hazkey-community"}
    runHook postInstall
  '';
  meta = common.meta // {description = "Hazkey Community dictionaries and shared assets";};
}
