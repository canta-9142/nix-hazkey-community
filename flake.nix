{
  description = "Hazkey Community for NixOS and Home Manager";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = {
    self,
    nixpkgs,
    ...
  }: let
    forSystems = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"];
  in {
    packages = forSystems (system: import ./packages nixpkgs.legacyPackages.${system});
    nixosModules.hazkey-community = import ./modules {
      inherit self;
      homeManager = false;
    };
    homeModules.hazkey-community = import ./modules {
      inherit self;
      homeManager = true;
    };
    formatter = forSystems (system: nixpkgs.legacyPackages.${system}.alejandra);
  };
}
