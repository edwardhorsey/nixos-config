{
  programs.ssh.extraConfig = ''
    Match host git.watta.gdn localuser root
      User git
      Port 222
      IdentityFile /etc/ssh/ssh_host_ned_ed25519_key
      IdentitiesOnly yes
  '';
}
