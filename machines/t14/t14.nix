{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base.nix
    ../../modules/zsh.nix
    ../../modules/ned-user.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.supportedFilesystems = [ "bcachefs" ];
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.hostName = "t14";
  networking.networkmanager.enable = true;

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  services.displayManager.cosmic-greeter = {
    enable = true;
  };

  services.desktopManager.cosmic = {
    enable = true;
  };

  programs.firefox.enable = true;
  programs._1password.enable = true;
  programs._1password-gui.enable = true;
  programs.steam.enable = true;
  programs.git = {
    enable = true;
    config = {
      user.name = "Ned";
      user.email = "wned@proton.me";
      core.editor = "vim";
    };
  };
  programs.thunderbird.enable = true;
  programs.tmux = {
    enable = true;
    extraConfig = ''
      set -g mouse on
    '';
  };
  programs.direnv.enable = true;

  environment.systemPackages = with pkgs; [
    cifs-utils
    vscode
    plexamp
    obsidian
    nixfmt
    signal-desktop
    kdePackages.krdc
    tigervnc
    flameshot
    ghostty
    ente-auth
    libreoffice
    opencode
    opencode-desktop
    wl-clipboard
    wireguard-tools
    freetube
    lutris
    ut1999
    kdePackages.gwenview
  ];

  services.gnome.gnome-keyring = {
    enable = true;
  };

  services.openssh = {
    enable = true;
  };

  services.tailscale = {
    enable = true;
  };

  services.syncthing = {
    enable = true;
    openDefaultPorts = true;
    user = "ned";
    dataDir = "/home/ned/Syncthing";
  };

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

}
