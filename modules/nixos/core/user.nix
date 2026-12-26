_: let
  avatar = ../../../assets/avatar.jpeg;
in {
  flake.modules.nixos.user = {
    pkgs,
    config,
    lib,
    ...
  }: let
    userName = config.myConfig.user.name;
    accountsServiceIcon = "/var/lib/AccountsService/icons/${userName}";
    accountsServiceUserPath = "/var/lib/AccountsService/users/${userName}";
  in {
    options.myConfig.user = {
      name = lib.mkOption {
        type = lib.types.str;
        default = "rebiz";
        description = "Primary username for the system";
      };
      home = lib.mkOption {
        type = lib.types.str;
        default = "/home/${config.myConfig.user.name}";
        defaultText = lib.literalExpression ''"/home/<name>"'';
        description = "Primary user home directory";
      };
      passwordSecret = lib.mkOption {
        type = lib.types.str;
        default = "user_password_V15";
        description = "Name of the sops secret holding the primary user's hashed password";
      };
      sshKeys = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        description = "Authorized SSH public keys for the primary user";
      };
      mutable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Allow mutable users and passwords instead of managing the primary user password via sops";
      };
    };

    config = let
      isMutable = config.myConfig.user.mutable;
      hasPasswordSecret =
        !isMutable
        && (config ? sops && config.sops.secrets ? ${config.myConfig.user.passwordSecret});
    in {
      time.timeZone = "Asia/Kolkata";
      i18n.defaultLocale = "en_US.UTF-8";
      i18n.supportedLocales = ["en_US.UTF-8/UTF-8"];

      programs.fish.enable = true;

      users = {
        mutableUsers = isMutable;

        users.${userName} =
          {
            isNormalUser = true;
            home = config.myConfig.user.home;
            extraGroups = ["wheel" "networkmanager" "video" "audio" "render"];
            shell = pkgs.fish;
            openssh.authorizedKeys.keys = config.myConfig.user.sshKeys;
          }
          // lib.optionalAttrs hasPasswordSecret {
            hashedPasswordFile = config.sops.secrets.${config.myConfig.user.passwordSecret}.path;
          };
      };

      security.sudo-rs = {
        enable = true;
        extraConfig = ''
          Defaults lecture = never
        '';
      };

      systemd.tmpfiles.rules = [
        "L+ ${accountsServiceIcon} - - - - ${avatar}"
        "f+ ${accountsServiceUserPath} 0600 root root - [User]\\nIcon=${accountsServiceIcon}\\nSystemAccount=false\\n"
      ];
    };
  };
}
