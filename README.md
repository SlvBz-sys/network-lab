# network-lab

Воспроизводимый стенд «офис с филиалом» на RouterOS CHR 7.15+ в GNS3: VLAN, транки, NAT, firewall, DHCP/DNS и маршрутизация между сегментами. Конфиги рассчитаны на CHR 7.15+ и чистую конфигурацию RouterOS.

## Что внутри

Два роутера RouterOS CHR и один коммутатор GNS3. R1 — edge: WAN, NAT, firewall, DHCP/DNS и шлюзы всех VLAN. R2 — access: транк к R1 через SW1, access-порты VLAN 10 и 20, управление в VLAN 99. VLAN 10 и 20 растянуты на оба роутера, гостевой VLAN 30 выведен только на R1: R2 не маршрутизирует рабочие сегменты, а коммутирует их в общий транк.

| VLAN | Назначение | Подсеть | Шлюз | DHCP |
| --- | --- | --- | --- | --- |
| 10 | Офис | 10.10.10.0/24 | 10.10.10.1 | да, pool-vlan10 |
| 20 | Серверы | 10.10.20.0/24 | 10.10.20.1 | нет, статика |
| 30 | Гости | 10.10.30.0/24 | 10.10.30.1 | да, pool-vlan30 |
| 99 | Управление | 10.10.99.0/24 | 10.10.99.1 | нет, статика |

Гости изолированы: интернет доступен, VLAN 10/20/99 — нет. WinBox и SSH на R1 и R2 разрешены только из VLAN 99.

## Схема

ISP–R1–SW1–R2, сегменты выведены на access-порты R1 и R2. Та же диаграмма лежит в [topology.mermaid](./topology/topology.mermaid).

```mermaid
flowchart LR
  ISP["ISP<br/>cloud / NAT node"]
  R1["R1 edge<br/>RouterOS CHR 7.15+<br/>mgmt 10.10.99.1"]
  SW["SW1<br/>GNS3 Ethernet switch"]
  R2["R2 access<br/>RouterOS CHR 7.15+<br/>mgmt 10.10.99.2"]
  V10["VLAN 10 office<br/>10.10.10.0/24"]
  V20["VLAN 20 servers<br/>10.10.20.0/24"]
  V30["VLAN 30 guest<br/>10.10.30.0/24"]
  V99["VLAN 99 management<br/>10.10.99.0/24"]

  ISP -->|ether1 DHCP| R1
  R1 -->|ether2 trunk 10,20,99| SW
  SW -->|ether1 trunk 10,20,99| R2
  R1 -->|ether3 access VLAN 10| V10
  R1 -->|ether4 access VLAN 20| V20
  R1 -->|ether5 access VLAN 30| V30
  R2 -->|ether2 access VLAN 10| V10
  R2 -->|ether3 access VLAN 20| V20
  R1 -->|vlan99 interface| V99
  R2 -->|ether4 access VLAN 99| V99
```

## Адресный план

### Устройства

| Устройство | Роль | IP управления |
| --- | --- | --- |
| R1 | edge: WAN, NAT, firewall, DHCP/DNS, шлюзы VLAN | 10.10.99.1 |
| R2 | access: транк, access-порты, MGMT | 10.10.99.2 |
| SW1 | Ethernet switch GNS3, L2 без IP | — |
| ISP | cloud/NAT-нода GNS3 или роутер провайдера | — |

### Интерфейсы и VLAN

| Устройство | Интерфейс | Режим | VLAN | IP |
| --- | --- | --- | --- | --- |
| R1 | ether1 | WAN, DHCP client | — | от ISP |
| R1 | ether2 | trunk к SW1 | tagged 10,20,99 | — |
| R1 | ether3 | access | 10 | — |
| R1 | ether4 | access | 20 | — |
| R1 | ether5 | access | 30 | — |
| R1 | vlan10 | L3, шлюз | 10 | 10.10.10.1/24 |
| R1 | vlan20 | L3, шлюз | 20 | 10.10.20.1/24 |
| R1 | vlan30 | L3, шлюз | 30 | 10.10.30.1/24 |
| R1 | vlan99 | L3, MGMT | 99 | 10.10.99.1/24 |
| R2 | ether1 | trunk к SW1 | tagged 10,20,99 | — |
| R2 | ether2 | access | 10 | — |
| R2 | ether3 | access | 20 | — |
| R2 | ether4 | access, MGMT | 99 | — |
| R2 | vlan99 | L3, MGMT | 99 | 10.10.99.2/24 |

### Пулы DHCP

| Пул | Диапазон | Шлюз | DNS | Lease |
| --- | --- | --- | --- | --- |
| pool-vlan10 | 10.10.10.100–200 | 10.10.10.1 | 10.10.10.1 | 1d |
| pool-vlan30 | 10.10.30.100–200 | 10.10.30.1 | 10.10.30.1 | 1h |

Расчёт подсетей, резервы и статические адреса — [addressing.md](./docs/addressing.md). Адрес WAN динамический: его выдаёт провайдер, NAT настроен через masquerade и от конкретного адреса не зависит.

## Как собрать

1. Скачайте образ CHR 7.15+ с mikrotik.com/download и добавьте его в GNS3 как QEMU-узел (Preferences → QEMU VMs → New) или импортируйте готовый appliance.
2. Создайте проект: R1, R2, Ethernet switch SW1 и нода ISP (NAT-нода GNS3 или отдельный роутер с DHCP-сервером). В свойствах QEMU-узлов укажите не менее 5 сетевых адаптеров: CHR создаёт ether1–ether5 по числу NIC, без этого импорт упадёт на несуществующем интерфейсе.
3. Соедините узлы:

```text
ISP      -- R1 ether1 (WAN)
R1 ether2 -- SW1 port 0
R2 ether1 -- SW1 port 1
R1 ether3 / ether4 / ether5 -- хосты VLAN 10 / 20 / 30 (опционально)
R2 ether2 / ether3 / ether4 -- хосты VLAN 10 / 20 / MGMT (опционально)
```

4. Приведите CHR к чистой конфигурации и перезагрузите:

```routeros
/system reset-configuration no-defaults=yes skip-backup=yes
```

Иначе останутся дефолтный bridge и DHCP-клиент на ether1, и импорт добавит дубли.

5. Загрузите [r1-edge.rsc](./configs/r1-edge.rsc) на R1: WinBox по MAC-адресу (до появления IP) → Files → перетащите файл, либо задайте временный адрес в консоли и скопируйте файл через scp. Затем в консоли:

```routeros
/import file-name=r1-edge.rsc
```

Если загрузить файл некуда, вставьте его содержимое в консоль GNS3 — результат тот же.

6. Повторите шаг 5 для R2 с [r2-access.rsc](./configs/r2-access.rsc). После импорта смените пароли: `/user set admin password=...` и пароль netadmin (в конфиге заглушка `CHANGEME` — обязательно замените её после импорта).

7. Настройте бэкап. Скрипт ходит по SSH-ключу: загрузите публичный ключ на роутеры через WinBox → Files и импортируйте его командой `/user ssh-keys import public-key-file=id_ed25519.pub user=netadmin`. Запускайте [backup-export.sh](./scripts/backup-export.sh) с машины в VLAN 99, сервисы SSH/WinBox ограничены этой подсетью:

```bash
ROUTER_HOSTS="10.10.99.1 10.10.99.2" ./scripts/backup-export.sh
```

## Проверка

Базовое состояние R1:

```routeros
/system identity print
/interface bridge vlan print
/ip address print
/ip route print
/ip dhcp-server lease print
```

Что должно быть в выводе:

- identity — r1-edge;
- bridge vlan — записи для VLAN 10, 20, 30, 99 с ожидаемыми tagged/untagged;
- ip address — четыре адреса 10.10.x.1/24 на vlan-интерфейсах и динамический адрес на ether1;
- ip route — default через WAN от DHCP-клиента и connected-маршруты сегментов;
- dhcp lease — аренды из 10.10.10.0/24 и 10.10.30.0/24 после подключения клиентов.

Связность и трафик:

```routeros
/ping 10.10.99.2 count=4
/tool traceroute 10.10.99.2 count=3
/tool traceroute 8.8.8.8 count=3
/tool torch interface=ether2
```

- ping 10.10.99.2 — 4 ответа, 0% loss;
- traceroute до 10.10.99.2 — один хоп: транк и VLAN 99 работают;
- traceroute до 8.8.8.8 — первый хоп равен адресу шлюза провайдера;
- torch на ether2 показывает трафик из 10.10.10.0/24, 10.10.20.0/24 и 10.10.99.0/24, на ether3 — только из 10.10.10.0/24;
- `/ip firewall filter print stats` — растут счётчики accept, `/ip firewall nat print stats` — растёт masquerade.

С хостов:

```text
# VLAN 10
ping 10.10.10.1
ping 10.10.20.10   # сервер из VLAN 20
ping 8.8.8.8

# VLAN 30, гость
ping 8.8.8.8
ping 10.10.10.10   # хост VLAN 10, должен истечь по таймауту: изоляция гостей
```

Полный чек-лист команд — [r1-validation.rsc](./configs/r1-validation.rsc).

## Грабли

1. VLAN не добавлен в `/interface bridge vlan`. При `vlan-filtering=yes` кадры этого VLAN молча дропаются: линк есть, ping не идёт. Проверяйте `/interface bridge vlan print` и `/interface bridge port print`.
2. Перепутаны `tagged` и `untagged`, забыт `pvid`. Access-порт должен быть в `untagged` и иметь `pvid=<VLAN>`, транк — в `tagged`. Симптом: один VLAN работает, остальные нет.
3. DHCP-сервер повешен не на тот интерфейс. Если шлюз VLAN — это `vlan10`, DHCP-сервер должен слушать `vlan10`, а не `br-lan`, и наоборот. Симптом: клиент не получает адрес, хотя broadcast доходит.
4. Нет правила `established,related` в input/forward. Ответный трафик дропается, ping идёт в одну сторону. Первым правилом ставьте accept established,related, затем drop invalid.
5. Порядок в NAT и mangle. `mark-routing` в mangle и `dst-nat` отрабатывают до `srcnat`; неверный порядок или drop в filter выше accept убивают выход в интернет. Смотрите `/ip firewall filter print stats`, `/ip firewall nat print stats` и `/ip firewall mangle print stats`.
6. IP на `br-lan` вместо VLAN-интерфейса. Адрес шлюза должен быть на `vlan10`/`vlan20`, иначе из VLAN шлюз недоступен. Включение `vlan-filtering=yes` без записи для VLAN 99 отрезает управление — консоль держите под рукой.

## Что дальше

- OSPF и отдельная транзитная подсеть между R1 и R2 вместо статического маршрута.
- WireGuard до реального филиала вместо эмуляции транком.
- CAPsMAN и гостевой Wi-Fi на VLAN 30.
- UserGate или IDS/IPS в разрыв, логирование трафика.
- IPv6: SLAAC и DHCPv6 в тех же VLAN.
- Мониторинг: syslog, Netwatch, Zabbix.
- Автотесты через RouterOS API (librouteros) или Ansible.
- Расписание бэкапов: cron + [backup-export.sh](./scripts/backup-export.sh).

## Дополнительные материалы

- [Лабораторные сценарии](docs/labs.md) — VLAN, изоляция гостей,
  DHCP/DNS, firewall, QoS, SNMP, резервное копирование.
- [Эксплуатация и типовые операции](docs/operations.md) — проверка
  состояния, бэкапы, гигиена, диагностика.
- [Адресный план](docs/addressing.md) — вся адресация стенда.

## Лицензия

MIT, см. [LICENSE](./LICENSE).
