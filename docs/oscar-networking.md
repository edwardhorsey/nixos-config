# Oscar Networking

Oscar uses a whole-host nftables kill switch. Public IPv4 and IPv6 traffic is
allowed only through the `proton` WireGuard interface, while traffic to the
homelab remains direct.

## WireGuard Requirement

With a full-tunnel default route, `wg-quick` automatically assigns the first
available firewall mark starting at 51820. Oscar's nftables policy expects that
default mark, displayed by WireGuard as `0xca6c`. Verify the current tunnel uses
that value before installing the firewall. An explicit `FwMark = 51820` under
`[Interface]` is optional.

The Proton peer must route both address families:

```ini
AllowedIPs = 0.0.0.0/0, ::/0
```

The `[Interface]` `Address` setting must also contain both the IPv4 and IPv6
tunnel addresses supplied by Proton.

Use a numeric Proton endpoint so tunnel startup does not depend on public DNS.
The firewall identifies WireGuard transport by its packet mark, so it does not
contain a Proton endpoint address or subnet.

## Access Policy

The homelab network in `modules/homelab-network.nix` can access:

| Port | Service |
| ---: | --- |
| 22 | SSH |
| 5030 | slskd web interface |
| 8080 | SABnzbd |
| 8945 | Pinchflat |
| 9696 | Prowlarr |

Soulseek port `50300` is intentionally closed. Proton port forwarding is not
configured.

The download services start after the WireGuard startup attempt. They remain
available on the homelab if the tunnel later fails, but the output kill switch
prevents them from falling back to the physical Internet connection.

## Deployment

Treat firewall and VPN changes as high risk. Keep Proxmox console access and an
existing SSH session available.

The previous configuration appended rules directly to the kernel iptables
chains. Those rules can survive a normal `test` or `switch`, so the first
migration must boot cleanly into the nftables generation instead of testing it
over the running iptables state.

Before installing the generation, confirm the current tunnel mark, dual-stack
addresses and routes, numeric endpoint, and physical interface name:

```bash
sudo wg show proton fwmark
ip link show ens18
```

Install the new generation for boot without activating it over the current
firewall, then reboot from a Proxmox console session:

```bash
sudo nixos-rebuild boot --flake .#oscar
sudo reboot
```

If Oscar does not return with working homelab access, select the previous NixOS
generation from the boot menu.

Verify the configured mark and tunnel:

```bash
sudo wg show proton fwmark
sudo wg show proton
sudo nft list table inet vpn-killswitch
read -r IPME_V4 _ < <(getent ahostsv4 ip.me)
read -r IPME_V6 _ < <(getent ahostsv6 ip.me)
test -n "$IPME_V4"
test -n "$IPME_V6"
curl -4 --resolve "ip.me:443:$IPME_V4" https://ip.me
curl -6 --resolve "ip.me:443:[$IPME_V6]" https://ip.me
```

The mark should be `0xca6c`, which is hexadecimal for 51820. Both public
addresses should belong to Proton.

Stop the tunnel and verify that public traffic fails while homelab access
continues:

```bash
sudo systemctl stop wg-quick-proton.service
curl --max-time 10 --interface ens18 -4 --resolve "ip.me:443:$IPME_V4" https://ip.me
curl --max-time 10 --interface ens18 -6 --resolve "ip.me:443:[$IPME_V6]" https://ip.me
ping -c 3 192.168.233.240
timeout 10 stat /mnt/jas /mnt/music
```

Both `curl` commands must fail even though DNS is bypassed and the physical
interface is selected explicitly. SSH from the homelab and the bounded NAS I/O
check must remain available.

Restart and verify recovery:

```bash
sudo systemctl start wg-quick-proton.service
sudo wg show proton
curl -4 --resolve "ip.me:443:$IPME_V4" https://ip.me
curl -6 --resolve "ip.me:443:[$IPME_V6]" https://ip.me
```

After those checks pass, finalize the running generation explicitly:

```bash
sudo nixos-rebuild switch --flake .#oscar
```

Repeat the IPv4, IPv6, NAS, SSH, and service tests after future firewall or
WireGuard changes.
