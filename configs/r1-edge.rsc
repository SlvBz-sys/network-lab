# network-lab / R1 edge
# RouterOS CHR 7.15+
# WAN: ether1, DHCP client from ISP
# LAN: br-lan with VLAN filtering
#   ether2 - trunk to SW1, tagged VLAN 10,20,99
#   ether3 - access VLAN 10 (office)
#   ether4 - access VLAN 20 (servers)
#   ether5 - access VLAN 30 (guest)
# Apply on a clean RouterOS: /import file-name=r1-edge.rsc

# ==== identity ====
/system identity set name=r1-edge

# ==== bridge ====
/interface bridge add name=br-lan vlan-filtering=yes comment="LAN bridge"
/interface bridge port add bridge=br-lan interface=ether2 comment="trunk to SW1"
/interface bridge port add bridge=br-lan interface=ether3 pvid=10 comment="access VLAN 10"
/interface bridge port add bridge=br-lan interface=ether4 pvid=20 comment="access VLAN 20"
/interface bridge port add bridge=br-lan interface=ether5 pvid=30 comment="access VLAN 30"

# ==== vlan interfaces ====
/interface vlan add name=vlan10 vlan-id=10 interface=br-lan comment="office"
/interface vlan add name=vlan20 vlan-id=20 interface=br-lan comment="servers"
/interface vlan add name=vlan30 vlan-id=30 interface=br-lan comment="guest"
/interface vlan add name=vlan99 vlan-id=99 interface=br-lan comment="management"

# ==== bridge vlan table ====
/interface bridge vlan add bridge=br-lan vlan-ids=10 tagged=br-lan,ether2 untagged=ether3
/interface bridge vlan add bridge=br-lan vlan-ids=20 tagged=br-lan,ether2 untagged=ether4
/interface bridge vlan add bridge=br-lan vlan-ids=30 tagged=br-lan untagged=ether5
/interface bridge vlan add bridge=br-lan vlan-ids=99 tagged=br-lan,ether2

# ==== ip addresses ====
/ip address add address=10.10.10.1/24 interface=vlan10 comment="office gateway"
/ip address add address=10.10.20.1/24 interface=vlan20 comment="servers gateway"
/ip address add address=10.10.30.1/24 interface=vlan30 comment="guest gateway"
/ip address add address=10.10.99.1/24 interface=vlan99 comment="management"

# ==== wan ====
/ip dhcp-client add interface=ether1 disabled=no add-default-route=yes use-peer-dns=no comment="WAN from ISP"

# ==== dns ====
/ip dns set servers=1.1.1.1,8.8.8.8 allow-remote-requests=yes

# ==== dhcp ====
/ip pool add name=pool-vlan10 ranges=10.10.10.100-10.10.10.200
/ip pool add name=pool-vlan30 ranges=10.10.30.100-10.10.30.200
/ip dhcp-server add name=dhcp-vlan10 interface=vlan10 address-pool=pool-vlan10 lease-time=1d disabled=no
/ip dhcp-server add name=dhcp-vlan30 interface=vlan30 address-pool=pool-vlan30 lease-time=1h disabled=no
/ip dhcp-server network add address=10.10.10.0/24 gateway=10.10.10.1 dns-server=10.10.10.1
/ip dhcp-server network add address=10.10.30.0/24 gateway=10.10.30.1 dns-server=10.10.30.1

# ==== interface lists ====
/interface list add name=LAN
/interface list member add list=LAN interface=vlan10
/interface list member add list=LAN interface=vlan20
/interface list member add list=LAN interface=vlan30
/interface list member add list=LAN interface=vlan99

# ==== firewall: input ====
/ip firewall filter add chain=input action=accept connection-state=established,related comment="established, related"
/ip firewall filter add chain=input action=drop connection-state=invalid comment="invalid"
/ip firewall filter add chain=input action=accept protocol=icmp comment="ICMP"
/ip firewall filter add chain=input action=accept in-interface=vlan99 protocol=tcp dst-port=22,8291 comment="SSH and WinBox from VLAN 99"
/ip firewall filter add chain=input action=accept in-interface-list=LAN protocol=udp dst-port=53 comment="DNS from LAN"
/ip firewall filter add chain=input action=accept in-interface-list=LAN protocol=tcp dst-port=53 comment="DNS from LAN"
/ip firewall filter add chain=input action=accept in-interface-list=LAN protocol=udp dst-port=67 comment="DHCP from LAN"
/ip firewall filter add chain=input action=drop in-interface=ether1 comment="drop WAN input"
/ip firewall filter add chain=input action=drop comment="drop other input"

# ==== firewall: forward ====
/ip firewall filter add chain=forward action=accept connection-state=established,related comment="established, related"
/ip firewall filter add chain=forward action=drop connection-state=invalid comment="invalid"
/ip firewall filter add chain=forward action=accept in-interface=vlan30 out-interface=ether1 comment="guest to internet"
/ip firewall filter add chain=forward action=drop in-interface=vlan30 comment="guest isolation"
/ip firewall filter add chain=forward action=accept in-interface-list=LAN out-interface-list=LAN comment="inter-VLAN routing"
/ip firewall filter add chain=forward action=accept in-interface-list=LAN out-interface=ether1 comment="LAN to internet"
/ip firewall filter add chain=forward action=drop comment="drop other forward"

# ==== nat ====
/ip firewall nat add chain=srcnat action=masquerade out-interface=ether1 comment="masquerade to WAN"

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
