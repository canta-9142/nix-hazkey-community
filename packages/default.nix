pkgs: let
  version = "0.2.51";
  revision = "e5f6c56db916bfb90955c38c022e243dc5d69cb6";
  src = pkgs.fetchFromGitHub {
    owner = "presire";
    repo = "hazkey-community";
    rev = revision;
    hash = "sha256-KRSyFizGRwBE7qp96SYXbjZxL3HflrUfzXcO6O+G4zI=";
  };
  inherit (pkgs.stdenv.hostPlatform) system;
  release =
    {
      x86_64-linux = {
        arch = "amd64";
        multiarch = "x86_64-linux-gnu";
        hash = "sha256-O3AFNxrCpkxTL7eX18Dr1FH5hcQdeSJuf+UGj3DnmTE=";
      };
      aarch64-linux = {
        arch = "arm64";
        multiarch = "aarch64-linux-gnu";
        hash = "sha256-2VIabVXV3iV2XQn6UAtfvlbUpZ03c3DIgOwW491kk1M=";
      };
    }.${
      system
    };
  debFileName = "fcitx5-hazkey-community_${version}-1.trixie_${release.arch}.deb";
  deb = pkgs.fetchurl {
    url = "https://github.com/presire/hazkey-community/releases/download/v${version}-community/${debFileName}";
    inherit (release) hash;
  };
  buildInfo = pkgs.writeText "build-info.json" (builtins.toJSON {
      upstream = {inherit version revision;};
      inherit system;
      debianAsset = {
        fileName = debFileName;
        sha256 = release.hash;
      };
    }
    + "\n");
  common = {
    inherit src version;
    installDocumentation = sourceDir: ''
      install -Dm644 "${sourceDir}/LICENSE" "$out/share/licenses/hazkey-community/LICENSE"
      cp -r "${sourceDir}/ThirdPartyLicenses" "$out/share/licenses/hazkey-community/"
      install -Dm644 "${buildInfo}" "$out/share/doc/hazkey-community/build-info.json"
    '';
    meta = {
      homepage = "https://github.com/presire/hazkey-community";
      license = with pkgs.lib.licenses; [mit asl20 bsd2 bsd3 cc-by-sa-40 unicode-dfs-2016];
      platforms = ["x86_64-linux" "aarch64-linux"];
    };
  };
  assets = pkgs.callPackage ./assets.nix {inherit common deb;};
  llama = pkgs.callPackage ./llama.nix {
    inherit common deb;
    inherit (release) multiarch;
  };
  server = pkgs.callPackage ./server.nix {
    inherit common llama;
    dictionary = assets;
  };
  settings = pkgs.callPackage ./client.nix {
    inherit common server assets;
    component = "hazkey-settings";
  };
  fcitxAddon = pkgs.callPackage ./client.nix {
    inherit common server assets settings;
    component = "fcitx5-hazkey";
  };
  ibusEngine = pkgs.callPackage ./client.nix {
    inherit common server assets settings;
    component = "ibus-hazkey";
  };
  bundle = pkgs.symlinkJoin {
    pname = "hazkey-community";
    inherit version;
    paths = [server settings fcitxAddon];
    postBuild = ''
      rm -r "$out/share/licenses/hazkey-community" "$out/share/doc/hazkey-community/build-info.json"
      ${common.installDocumentation "${assets}/share/hazkey-community"}
    '';
    meta =
      common.meta
      // {
        description = "Hazkey Community server, settings and Fcitx 5 addon";
        mainProgram = "hazkey-community-settings";
      };
  };
in {
  default = bundle;
  hazkey-community = bundle;
  hazkey-community-server = server;
  hazkey-community-settings = settings;
  fcitx5-hazkey-community = fcitxAddon;
  ibus-hazkey-community = ibusEngine;
  dictionary = assets;
}
