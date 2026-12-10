# network-lab / R2 access
# RouterOS CHR 7.15+
# L2 access for VLAN 10 and VLAN 20, management in VLAN 99
#   ether1 - trunk to SW1 (tagged VLAN 10,20,99)
#   ether2 - access VLAN 10 (office)
#   ether3 - access VLAN 20 (servers)
#   ether4 - access VLAN 99 (management)
# Apply on a clean RouterOS: /import file-name=r2-access.rsc

# ==== identity ====
/system identity set name=r2-access

# ==== bridge ====
/interface bridge add name=br-lan vlan-filtering=yes comment="access bridge"
/interface bridge port add bridge=br-lan interface=ether1 comment="trunk to SW1"
/interface bridge port add bridge=br-lan interface=ether2 pvid=10 comment="access VLAN 10"
/interface bridge port add bridge=br-lan interface=ether3 pvid=20 comment="access VLAN 20"
/interface bridge port add bridge=br-lan interface=ether4 pvid=99 comment="access VLAN 99 management"

# ==== vlan interface ====
/interface vlan add name=vlan99 vlan-id=99 interface=br-lan comment="management"

# ==== bridge vlan table ====
/interface bridge vlan add bridge=br-lan vlan-ids=10 tagged=br-lan,ether1 untagged=ether2
/interface bridge vlan add bridge=br-lan vlan-ids=20 tagged=br-lan,ether1 untagged=ether3
/interface bridge vlan add bridge=br-lan vlan-ids=99 tagged=br-lan,ether1 untagged=ether4

# ==== management address ====
/ip address add address=10.10.99.2/24 interface=vlan99 comment="management"

# ==== routing ====
/ip route add dst-address=0.0.0.0/0 gateway=10.10.99.1 comment="default via R1"
/ip route add dst-address=10.10.0.0/16 gateway=10.10.99.1 comment="lab segments via R1"

# ==== dns ====
/ip dns set servers=10.10.99.1

# ==== services ====
/ip service disable ftp
/ip service disable telnet
/ip service disable www
/ip service disable api
/ip service disable api-ssl
/ip service set winbox address=10.10.99.0/24
/ip service set ssh address=10.10.99.0/24

# ==== users ====
/user add name=netadmin group=full password="Lab-ChangeMe-2026" comment="lab admin, change password"

# ==== firewall: input ====
/ip firewall filter add chain=input action=accept connection-state=established,related comment="established, related"
/ip firewall filter add chain=input action=drop connection-state=invalid comment="invalid"
/ip firewall filter add chain=input action=accept protocol=icmp comment="ICMP"
/ip firewall filter add chain=input action=accept in-interface=vlan99 protocol=tcp dst-port=22,8291 comment="SSH and WinBox from VLAN 99"
/ip firewall filter add chain=input action=drop comment="drop other input"
