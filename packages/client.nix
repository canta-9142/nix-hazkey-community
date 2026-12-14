{
  lib,
  stdenv,
  cmake,
  ninja,
  pkg-config,
  protobuf,
  gettext,
  fcitx5,
  ibus,
  glib,
  qt6,
  common,
  component,
  assets,
  server,
  settings ? null,
}: let
  isFcitx = component == "fcitx5-hazkey";
  isIbus = component == "ibus-hazkey";
  isSettings = component == "hazkey-settings";
  cmakeVariable = name: "$" + "{${name}}";
  pname = "${lib.removeSuffix "-hazkey" component}-hazkey-community";
in
  stdenv.mkDerivation {
    pname =
      if isSettings
      then "hazkey-community-settings"
      else pname;
    inherit (common) src version;
    strictDeps = true;

    nativeBuildInputs =
      [cmake ninja pkg-config protobuf gettext]
      ++ lib.optional isFcitx fcitx5
      ++ lib.optionals isSettings [qt6.qttools qt6.wrapQtAppsHook];

    buildInputs =
      [protobuf]
      ++ lib.optional isFcitx fcitx5
      ++ lib.optionals isIbus [ibus glib]
      ++ lib.optionals isSettings [qt6.qtbase qt6.qttools qt6.qtwayland];

    cmakeDir = "../${component}";
    cmakeFlags =
      ["-DBUILD_TESTING=OFF"]
      ++ lib.optional isFcitx "-DFCITX_INSTALL_USE_FCITX_SYS_PATHS=OFF";

    postPatch =
      ''
        substituteInPlace hazkey-frontend-common/CMakeLists.txt hazkey-settings/CMakeLists.txt \
          --replace-fail '${cmakeVariable "CMAKE_INSTALL_FULL_BINDIR"}/hazkey-community-server' '${lib.getExe server}'
      ''
      + lib.optionalString isFcitx ''
        substituteInPlace fcitx5-hazkey/src/hazkey_config.h \
          --replace-fail '"hazkey-community-settings"' '"${lib.getExe settings}"'
      ''
      + lib.optionalString isIbus ''
        substituteInPlace ibus-hazkey/src/CMakeLists.txt \
          --replace-fail '${cmakeVariable "CMAKE_INSTALL_FULL_BINDIR"}/hazkey-community-settings' '${lib.getExe settings}'
      ''
      + lib.optionalString isSettings ''
        substituteInPlace hazkey-settings/CMakeLists.txt \
          --replace-fail 'set(CMAKE_CXX_STANDARD 17)' 'set(CMAKE_CXX_STANDARD 20)' \
          --replace-fail 'find_package(Qt6 REQUIRED COMPONENTS Test)' $'if(BUILD_TESTING)\nfind_package(Qt6 REQUIRED COMPONENTS Test)'
        printf '\nendif()\n' >> hazkey-settings/CMakeLists.txt
      '';

    postInstall =
      lib.optionalString isSettings ''
        rm "$out/bin/hazkey-community-settings"
        mv "$out/lib/hazkey-community/hazkey-community-settings" "$out/bin/"
        ln -s "${assets}/share/icons" "$out/share/icons"
      ''
      + common.installDocumentation "${assets}/share/hazkey-community";

    meta =
      common.meta
      // {
        description =
          {
            fcitx5-hazkey = "Hazkey Community Fcitx 5 addon";
            ibus-hazkey = "Hazkey Community IBus engine";
            hazkey-settings = "Hazkey Community settings application";
          }.${
            component
          };
      }
      // lib.optionalAttrs isIbus {isIbusEngine = true;}
      // lib.optionalAttrs isSettings {mainProgram = "hazkey-community-settings";};
  }
