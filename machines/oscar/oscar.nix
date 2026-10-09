{
  config,
  lib,
  pkgs,
  ...
}:

let
  physicalInterface = "ens18";
  vpnService = "wg-quick-proton.service";
  vpnOrderedService = {
    wants = [ vpnService ];
    after = [ vpnService ];
  };
in
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base.nix
    ../../modules/zsh.nix
    ../../modules/ned-user.nix
  ];

  age.secrets."oscar-slskd-config" = {
    file = ../../secrets/oscar-slskd-config.age;
    owner = "ned";
    mode = "0400";
  };

  age.secrets."oscar-sabnzbd-config" = {
    file = ../../secrets/oscar-sabnzbd-config.age;
    owner = "ned";
    mode = "0400";
  };

  age.secrets."oscar-wireguard-config" = {
    file = ../../secrets/oscar-wireguard-config.age;
    mode = "0400";
  };

  age.identityPaths = [
    "/etc/ssh/ssh_host_ned_ed25519_key"
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  networking.hostName = "oscar";
  networking.dhcpcd.wait = "ipv4";
  services.openssh.openFirewall = false;

  environment.systemPackages = with pkgs; [
    beets
    cifs-utils
  ];

  fileSystems."/mnt/jas" = {
    device = "${config.homelab.nasIp}:/mnt/JAS/media/media";
    fsType = "nfs";
  };

  fileSystems."/mnt/music" = {
    device = "${config.homelab.nasIp}:/mnt/JAS/docs/music";
    fsType = "nfs";
  };

  users.groups.nas-users = {
    gid = 3000;
  };

  users.users.ned.extraGroups = lib.mkAfter [ "nas-users" ];

  services.sabnzbd = {
    enable = true;
    user = "ned";
    group = "nas-users";
    openFirewall = false;
    configFile = null;
    allowConfigWrite = false;
    secretFiles = [ config.age.secrets."oscar-sabnzbd-config".path ];
    settings = {
      misc = {
        host = "0.0.0.0";
        download_dir = "/mnt/jas/downloads/sabnzbd/incomplete";
        complete_dir = "/mnt/jas/downloads/sabnzbd/complete";
        host_whitelist = "usenet.watta.gdn";
        local_ranges = "${config.homelab.network}, 100.64.0.0/10, fd7a:115c:a1e0::/48";
        config_lock = true;
        # nixpkgs pins this to 4, but sabnzbd 5.x has 5 config conversions.
        # Without this, conversion 5 runs at every start, marks the read-only
        # config dirty and reports "Configuration locked, cannot save settings".
        config_conversion_version = 5;
        direct_unpack_tested = true;
        fixed_ports = true;
      };
      servers."eweka" = {
        enable = true;
        host = "news.eweka.nl";
        displayname = "Eweka";
        name = "Eweka";
        connections = 50;
        priority = 1;
        expire_date = "";
      };
      servers."bulknews" = {
        enable = true;
        host = "news.bulknews.eu";
        displayname = "Bulknews";
        name = "Bulknews";
        connections = 30;
        priority = 2;
        expire_date = "";
      };
      categories = {
        "*" = {
          name = "*";
          order = 0;
          pp = 3;
          script = "None";
          dir = "";
          newzbin = "";
          priority = 0;
        };
        audio = {
          name = "audio";
          order = 3;
          pp = "";
          script = "Default";
          dir = "";
          newzbin = "";
          priority = -100;
        };
        software = {
          name = "software";
          order = 4;
          pp = "";
          script = "Default";
          dir = "";
          newzbin = "";
          priority = -100;
        };
        movies = {
          name = "movies";
          order = 1;
          pp = "";
          script = "Default";
          dir = "/mnt/jas/films";
          newzbin = "Movies*, movies*";
          priority = -100;
        };
        tv = {
          name = "tv";
          order = 2;
          pp = "";
          script = "Default";
          dir = "/mnt/jas/tv";
          newzbin = "Tv*, tv*";
          priority = -100;
        };
      };
    };
  };

  systemd.services.sabnzbd = vpnOrderedService // {
    unitConfig.RequiresMountsFor = [ "/mnt/jas" ];
  };

  services.slskd = {
    enable = true;
    openFirewall = false;
    user = "ned";
    group = "nas-users";
    domain = null;
    environmentFile = config.age.secrets."oscar-slskd-config".path;
    settings = {
      directories = {
        downloads = "/mnt/jas/slskd/downloads";
        incomplete = "/mnt/jas/slskd/incomplete";
      };
      shares = {
        directories = [
          "/mnt/jas/slskd/downloads"
          "/mnt/music/music-library"
        ];
      };
    };
  };

  systemd.services.slskd = vpnOrderedService // {
    unitConfig = {
      RequiresMountsFor = [
        "/mnt/jas"
        "/mnt/music"
      ];
    };
    serviceConfig = {
      ReadOnlyPaths = lib.mkForce [ ];
      ReadWritePaths = [
        "/mnt/jas/slskd"
        "/mnt/jas/slskd/downloads"
        "/mnt/jas/slskd/incomplete"
      ];
    };
  };

  services.prowlarr = {
    enable = true;
    openFirewall = false;
  };

  systemd.services.prowlarr = vpnOrderedService;

  services.pinchflat = {
    enable = true;
    user = "ned";
    group = "nas-users";
    openFirewall = false;
    mediaDir = "/mnt/jas/pinchflat/downloads";
    selfhosted = true;
  };

  systemd.services.pinchflat = vpnOrderedService // {
    unitConfig.RequiresMountsFor = [ "/mnt/jas" ];
  };

  networking.wg-quick.interfaces.proton = {
    configFile = config.age.secrets."oscar-wireguard-config".path;
  };

  networking.nftables = {
    enable = true;
    tables.vpn-killswitch = {
      family = "inet";
      content = ''
        chain output {
          type filter hook output priority filter; policy drop;

          oifname "lo" accept comment "Allow loopback"
          oifname "proton" accept comment "Allow tunneled traffic"

          ip daddr ${config.homelab.network} accept comment "Allow direct homelab traffic"

          ip daddr 255.255.255.255 udp sport 68 udp dport 67 accept comment "Allow DHCPv4"
          ip6 daddr ff02::1:2 udp sport 546 udp dport 547 accept comment "Allow DHCPv6"
          ip6 daddr fe80::/10 accept comment "Allow IPv6 link-local traffic"
          ip6 daddr ff02::/16 meta l4proto ipv6-icmp accept comment "Allow IPv6 neighbor discovery"

          meta l4proto udp meta mark 51820 accept comment "Allow WireGuard transport"

          counter drop comment "Block traffic outside Proton"
        }
      '';
    };
  };

  networking.firewall = {
    enable = true;
    backend = "nftables";
    extraInputRules = ''
      iifname "${physicalInterface}" ip saddr ${config.homelab.network} tcp dport { 22, 5030, 8080, 8945, 9696 } accept comment "Allow Oscar services from homelab"
    '';
  };

  systemd.services.dhcpcd = {
    requires = [ "nftables.service" ];
    after = [ "nftables.service" ];
  };
}
