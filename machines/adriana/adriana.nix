{
  config,
  lib,
  pkgs,
  secrets,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base.nix
    ../../modules/gitea-secrets-ssh.nix
    ../../modules/zsh.nix
    ../../modules/ned-user.nix
  ];

  age.secrets.adriana-media-credentials.file = "${secrets}/secrets/adriana-media-credentials.age";
  age.identityPaths = [
    "/etc/ssh/ssh_host_ned_ed25519_key"
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  networking.hostName = "adriana";
  networking.dhcpcd.wait = "ipv4";

  nixpkgs.config.permittedInsecurePackages = [
    "immich-2.7.5"
  ];

  environment.systemPackages = with pkgs; [
    cifs-utils
  ];

  fileSystems."/mnt/jas" = {
    device = "//${config.homelab.nasIp}/media";
    fsType = "cifs";
    options = [
      "credentials=${config.age.secrets.adriana-media-credentials.path}"
      "uid=1000"
      "gid=100"
      "vers=3.0"
    ];
  };

  fileSystems."/mnt/photos" = {
    device = "//${config.homelab.nasIp}/photos";
    fsType = "cifs";
    options = [
      "credentials=${config.age.secrets.adriana-media-credentials.path}"
      "uid=1000"
      "gid=100"
      "vers=3.0"
    ];
  };

  services.audiobookshelf = {
    enable = true;
    host = "0.0.0.0";
    port = 13378;
  };

  systemd.services.audiobookshelf.unitConfig.RequiresMountsFor = [ "/mnt/jas" ];

  services.immich = {
    enable = true;
    host = "0.0.0.0";
    port = 2283;
  };

  systemd.services.immich-server.unitConfig.RequiresMountsFor = [ "/mnt/photos" ];

  networking.firewall.interfaces.ens18.allowedTCPPorts = [
    13378
    2283
  ];
}
