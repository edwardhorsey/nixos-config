{ lib, ... }:

{
  options.homelab = {
    nasIp = lib.mkOption {
      type = lib.types.str;
      default = "192.168.233.240";
      description = "NAS IP address";
    };

    network = lib.mkOption {
      type = lib.types.str;
      default = "192.168.233.0/24";
      description = "Homelab network CIDR";
    };
  };
}
