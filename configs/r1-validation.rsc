# network-lab / R1 validation checklist
# Not a configuration file: do not import it. Run commands one by one
# in the RouterOS terminal (or paste blocks separately).
# Torch, ping and traceroute are interactive: do not /import this file.

# ==== identity and services ====
:put "== identity =="
/system identity print
:put "== services =="
/ip service print
:put "== users =="
/user print

# ==== layer 2 ====
:put "== bridge =="
/interface bridge print
:put "== bridge ports (pvid, trunk/access) =="
/interface bridge port print
:put "== bridge vlan table (expect VLAN 10,20,30,99) =="
/interface bridge vlan print
:put "== vlan interfaces =="
/interface vlan print

# ==== layer 3 ====
:put "== ip addresses (expect 10.10.10.1, 10.10.20.1, 10.10.30.1, 10.10.99.1) =="
/ip address print
:put "== routes (expect default via WAN from dhcp-client) =="
/ip route print
:put "== dns (allow-remote-requests=yes, forwarders set) =="
/ip dns print

# ==== dhcp ====
:put "== dhcp servers (expect dhcp-vlan10 and dhcp-vlan30) =="
/ip dhcp-server print
:put "== dhcp networks =="
/ip dhcp-server network print
:put "== dhcp leases (expect bound leases from 10.10.10.0/24 and 10.10.30.0/24) =="
/ip dhcp-server lease print

# ==== firewall and nat counters ====
:put "== filter rules and packet counters =="
/ip firewall filter print stats
:put "== nat rules and packet counters (masquerade must grow) =="
/ip firewall nat print stats
:put "== active connections =="
/ip firewall connection print

# ==== connectivity ====
:put "== ping R2 management (expect 4 replies, 0% loss) =="
/ping 10.10.99.2 count=4
:put "== traceroute R2 over VLAN 99 (expect one hop) =="
/tool traceroute 10.10.99.2 count=3
:put "== ping internet (expect replies if the ISP node provides internet) =="
/ping 8.8.8.8 count=4
:put "== traceroute (first hop must be the ISP gateway) =="
/tool traceroute 8.8.8.8 count=3

# ==== traffic on interfaces ====
# ether2 is the trunk: traffic from VLAN 10/20/99 subnets must be visible
# ether3 is access VLAN 10: only untagged office traffic
# stop with Ctrl+C
:put "== torch on trunk ether2 =="
/tool torch interface=ether2

# ==== logs ====
:put "== recent log =="
/log print

:put "== validation done =="
