{
  config,
  pkgs,
  ...
}:

let
  caddyWithNamecheap = pkgs.caddy.withPlugins {
    plugins = [ "github.com/caddy-dns/namecheap@v1.0.0" ];
    hash = "sha256-hJNEgVIAFrN11E+eL6MdBqRa/P9ExNH8LDLLApsAnBQ=";
  };
in
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base.nix
    ../../modules/zsh.nix
    ../../modules/ned-user.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  networking.hostName = "donato";

  age.secrets."donato-namecheap-env" = {
    file = ../../secrets/donato-namecheap-env.age;
    mode = "0400";
  };
  age.identityPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];

  services.tailscale = {
    enable = true;
    extraDaemonFlags = [ "--no-logs-no-support" ];
  };

  services.caddy = {
    enable = true;
    package = caddyWithNamecheap;
    environmentFile = config.age.secrets."donato-namecheap-env".path;

    virtualHosts."*.watta.gdn".extraConfig = ''
      tls {
        dns namecheap {
          api_key {env.NAMECHEAP_API_KEY}
          user {env.NAMECHEAP_API_USER}
          api_endpoint https://api.namecheap.com/xml.response
          client_ip {env.NAMECHEAP_CLIENT_IP}
        }

        propagation_delay 2m
        propagation_timeout 10m
        resolvers 1.1.1.1 1.0.0.1
      }

      @homeassistant host home.watta.gdn
      handle @homeassistant {
        reverse_proxy 192.168.233.130:8123
      }

      @adguard host ads.watta.gdn
      handle @adguard {
        reverse_proxy 192.168.233.133
      }

      @plex host plex.watta.gdn
      handle @plex {
        reverse_proxy 192.168.233.134:32400
      }

      @asustor host nas.watta.gdn
      handle @asustor {
        reverse_proxy 192.168.233.200:10267
      }

      @synology host snas.watta.gdn
      handle @synology {
        reverse_proxy 192.168.233.201:5000
      }

      @truenas host jas.watta.gdn
      handle @truenas {
        reverse_proxy 192.168.233.240
      }

      @audiobookshelf host audiobookshelf.watta.gdn
      handle @audiobookshelf {
        reverse_proxy 192.168.233.242:13378
      }

      @immich host photos.watta.gdn
      handle @immich {
        reverse_proxy 192.168.233.242:2283
      }

      @pinchflat host yt.watta.gdn
      handle @pinchflat {
        reverse_proxy 192.168.233.244:8945
      }

      @prowlarr host search.watta.gdn
      handle @prowlarr {
        reverse_proxy 192.168.233.244:9696
      }

      @sabnzbd host usenet.watta.gdn
      handle @sabnzbd {
        reverse_proxy 192.168.233.244:8080
      }

      @slskd host slskd.watta.gdn
      handle @slskd {
        reverse_proxy 192.168.233.244:5030
      }

      @baikal host caldav.watta.gdn
      handle @baikal {
        reverse_proxy 192.168.233.246:8002
      }

      @beszel host beszel.watta.gdn
      handle @beszel {
        reverse_proxy 192.168.233.246:8090
      }

      @freshrss host rss.watta.gdn
      handle @freshrss {
        reverse_proxy 192.168.233.246:8081
      }

      @gitea host git.watta.gdn
      handle @gitea {
        reverse_proxy 192.168.233.246:3000
      }

      @uptimekuma host monitor.watta.gdn
      handle @uptimekuma {
        reverse_proxy 192.168.233.246:3001
      }

      @syncthing host syncthing.watta.gdn
      handle @syncthing {
        reverse_proxy 192.168.233.246:8384 {
          header_up Host localhost
        }
      }

      handle {
        respond "That's not a page!" 404
      }
    '';
  };

  systemd.services.caddy.restartTriggers = [
    config.age.secrets."donato-namecheap-env".file
  ];

  networking.firewall.interfaces = {
    ens18 = {
      allowedTCPPorts = [
        80
        443
      ];
      allowedUDPPorts = [ 443 ];
    };
    tailscale0 = {
      allowedTCPPorts = [
        80
        443
      ];
      allowedUDPPorts = [ 443 ];
    };
  };
}
