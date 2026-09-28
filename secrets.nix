let
  adriana = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIF2nGjBiNIuotvYq00pwatz8VHo+9P8mE6J68QAu0Y1N";
  dasha = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJRrL1fhZiT9Ad2yBCmEY7ffmJa7froZY4ZRsFtuoMYk";
  donato = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE2QP5ovbH3FTsqMYKsjExcFHLWCJiYT3U4JizEfNMff";
  oscar = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBwcElnf3G0KA6mLuhPg2iyUWLKv5UT+xEgDy6b9aRdH";
in
{
  "secrets/adriana-media-credentials.age" = {
    publicKeys = [ adriana ];
    armor = true;
  };
  "secrets/dasha-freshrss-password.age" = {
    publicKeys = [ dasha ];
    armor = true;
  };
  "secrets/dasha-restic-password.age" = {
    publicKeys = [ dasha ];
    armor = true;
  };
  "secrets/donato-namecheap-env.age" = {
    publicKeys = [ donato ];
    armor = true;
  };
  "secrets/oscar-sabnzbd-config.age" = {
    publicKeys = [ oscar ];
    armor = true;
  };
  "secrets/oscar-slskd-config.age" = {
    publicKeys = [ oscar ];
    armor = true;
  };
  "secrets/oscar-wireguard-config.age" = {
    publicKeys = [ oscar ];
    armor = true;
  };
}
