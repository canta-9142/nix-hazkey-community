{
  self,
  homeManager,
}: {
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.services.hazkey-community;
  inputMethod = config.i18n.inputMethod;
  packages = self.packages.${pkgs.stdenv.hostPlatform.system};
  server = cfg.server.package;
  settings = packages.hazkey-community-settings.override {inherit server;};
  fcitxAddon = packages.fcitx5-hazkey-community.override {inherit server settings;};
  ibusEngine = packages.ibus-hazkey-community.override {inherit server settings;};
  description = "Hazkey Community conversion server";
  serviceConfig = {
    ExecStart = lib.getExe server;
    Restart = "on-failure";
  };
  settingsPackages = lib.optional cfg.installHazkeySettings settings;
in {
  options.services.hazkey-community =
    {
      enable = lib.mkEnableOption "Hazkey Community";
      server.package = lib.mkPackageOption packages "hazkey-community-server" {};
      installHazkeySettings = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Install the Hazkey Community settings application.";
      };
      installFcitx5Addon = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Install the Hazkey Community addon when Fcitx 5 is enabled.";
      };
    }
    // lib.optionalAttrs (!homeManager) {
      installIBusEngine = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Install the Hazkey Community engine when IBus is enabled.";
      };
    };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      i18n.inputMethod.fcitx5.addons =
        lib.mkIf (inputMethod.enable && inputMethod.type == "fcitx5" && cfg.installFcitx5Addon)
        [fcitxAddon];
    }
    (
      if homeManager
      then {
        home.packages = settingsPackages;
        systemd.user.services.hazkey-community-server = {
          Unit = {
            Description = description;
            PartOf = ["graphical-session.target"];
          };
          Service = serviceConfig;
          Install.WantedBy = ["graphical-session.target"];
        };
      }
      else {
        environment.systemPackages = settingsPackages;
        i18n.inputMethod.ibus.engines =
          lib.mkIf (inputMethod.enable && inputMethod.type == "ibus" && cfg.installIBusEngine)
          [ibusEngine];
        systemd.user.services.hazkey-community-server = {
          inherit description serviceConfig;
          wantedBy = ["default.target"];
        };
      }
    )
  ]);
}
