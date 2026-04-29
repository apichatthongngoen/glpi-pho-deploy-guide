# GLPI Agent — ติดตั้งบนเครื่องลูก (Full ฟังก์ชัน)

> **GLPI Agent** = โปรแกรมเล็ก ๆ ที่ติดตั้งบนเครื่องลูก (Windows / Linux / macOS / ESXi)
> ทำหน้าที่ scan ข้อมูลและส่งกลับมาที่ GLPI Server อัตโนมัติ — ลด workload ที่ admin ต้องกรอกมือ

## ฟังก์ชันทั้งหมดของ GLPI Agent

| Task | ทำอะไร | ต้อง plugin บน server |
|---|---|---|
| **Inventory** | scan hardware + software ของเครื่องที่ติดตั้ง agent | GLPI Inventory (built-in v10+) |
| **NetDiscovery** | สแกน IP range หาอุปกรณ์ network (ARP scan + SNMP probe) | GLPI Inventory |
| **NetInventory** | scan อุปกรณ์ network เชิงลึกผ่าน SNMP (switch, router, printer) | GLPI Inventory |
| **ESX** | scan VMware ESXi/vCenter (host + VM list) | GLPI Inventory |
| **Collect** | เก็บไฟล์ / registry / output ของคำสั่งจากเครื่องลูก | GLPI Inventory |
| **Deploy** | ส่ง package ไปติดตั้งบนเครื่องลูก (silent install) | GLPI Inventory |
| **WakeOnLan** | ส่ง magic packet ปลุกเครื่อง | GLPI Inventory |
| **RemoteInventory** | ใช้ agent หนึ่งสแกนเครื่องอื่นผ่าน SSH/WinRM/WMI | GLPI Inventory |

> GLPI 10+ มี **Native Inventory** built-in — ไม่ต้องลง plugin แยก
> ส่วนงาน NetDiscovery / Deploy / Collect ต้องเปิด **plugin GLPI Inventory** เพิ่ม

## Architecture

```
┌──────────────────────────────────────────────────────────────┐
│                      GLPI Server                             │
│   (Docker container @ ~/glpi_server, port 7764)              │
│                                                              │
│   API: http://<server-ip>:7764/                              │
└────────────────────────────▲─────────────────────────────────┘
                             │ HTTP(S) POST (XML / JSON)
                             │
        ┌────────────────────┼────────────────────┐
        │                    │                    │
   ┌────┴─────┐        ┌─────┴────┐         ┌─────┴────┐
   │ Windows  │        │  Linux   │         │  macOS   │
   │  Agent   │        │  Agent   │         │  Agent   │
   └──────────┘        └──────────┘         └──────────┘
   (เครื่อง user)      (server)              (เครื่อง user)
        │
        │ SNMP / WMI / SSH (ใช้สแกนเครื่องอื่นในวง LAN)
        ▼
   ┌──────────────────────────────────────────┐
   │ Switch / Router / Printer / ESXi / etc.  │
   └──────────────────────────────────────────┘
```

## ขั้นที่ 0 — เตรียมฝั่ง Server

### 0.1 เปิด Native Inventory (ถ้ายังไม่ได้เปิด)

1. Login เป็น Super-Admin
2. **Setup → General → Inventory**
3. ติ๊ก **Enable inventory** = Yes → **Save**

ตรวจ endpoint ที่ agent จะใช้: `http://<server-ip>:7764/front/inventory.php`

### 0.2 ติดตั้ง Plugin GLPI Inventory (สำหรับงาน Net/Deploy/Collect)

1. **Setup → Marketplace** → ค้น `Inventory` → กดติดตั้ง **GLPI Inventory**
2. หลังติดตั้ง → Enable
3. รีสตาร์ต container เพื่อให้ task ใหม่ขึ้นทะเบียน:
   ```bash
   cd ~/glpi_server
   docker compose restart glpi
   ```

### 0.3 สร้าง Agent Token (optional แต่แนะนำ)

ใช้ token เป็น authentication แทน basic auth:

1. **Administration → Entities → Root entity → Inventory**
2. ตั้ง:
   - **Import volumes**: Yes
   - **Import software**: Yes
   - **Import monitor**: Yes (auto-link จอ)
   - **Import printer**: Yes
   - **Inventory tag**: เช่น `KPH`, `PHO-DEPT-IT` (ใช้ผูก agent กับ entity)

### 0.4 (ถ้าต้องการ HTTPS) ตั้ง reverse proxy

แนะนำใช้ Nginx Proxy Manager / Traefik หน้า GLPI เพื่อให้ agent ส่งแบบ HTTPS — ป้องกัน inventory ถูกดักกลางทาง

---

## ขั้นที่ 1 — ติดตั้ง GLPI Agent บน Windows

### 1.1 ดาวน์โหลด

ไป <https://github.com/glpi-project/glpi-agent/releases/latest>
เลือก:
- **GLPI-Agent-x.x.x-x64.msi** (ติดตั้งแบบมี GUI)
- หรือ **GLPI-Agent-x.x.x-x64.exe** (portable / silent)

### 1.2 ติดตั้งแบบ GUI (เครื่องเดียว)

1. ดับเบิลคลิก `.msi` → Next
2. กรอก **GLPI server URL**: `http://<server-ip>:7764/`
3. (optional) Tag: เช่น `KPH-FINANCE`
4. เลือก **Setup mode**: `Service` (รันเป็น Windows service) — แนะนำ
5. เลือก task ที่ต้องการ:
   - ✅ Inventory (default)
   - ✅ NetDiscovery (ถ้าจะ scan network)
   - ✅ NetInventory
   - ✅ ESX (ถ้ามี VMware)
   - ✅ Collect / Deploy / WakeOnLan (ถ้าใช้ plugin GLPI Inventory)
6. Finish → service จะ start อัตโนมัติ
7. รอ ~5 นาที → ตรวจที่ GLPI: **Assets → Computers** ต้องเจอเครื่องนี้

### 1.3 ติดตั้งแบบ Silent (deploy หลายเครื่องผ่าน GPO)

```cmd
msiexec /i GLPI-Agent-1.7.3-x64.msi /quiet ^
    SERVER="http://192.168.99.20:7764/" ^
    RUNNOW=1 ^
    TAG="PHO-DEPT-IT" ^
    EXECMODE=1 ^
    HTTPD_TRUST="192.168.99.0/24" ^
    ADD_FIREWALL_EXCEPTION=1
```

| ตัวเลือก | ความหมาย |
|---|---|
| `EXECMODE=1` | ติดตั้งเป็น Windows Service |
| `RUNNOW=1` | run inventory ทันทีหลังติดตั้ง |
| `TAG=` | tag ผูก agent กับ entity |
| `HTTPD_TRUST=` | IP/CIDR ที่อนุญาตให้ตอบ port 62354 (ใช้ทำ remote run จาก server) |
| `ADD_FIREWALL_EXCEPTION=1` | เปิด port 62354 ใน Windows firewall |

### 1.4 Deploy ผ่าน Group Policy (AD)

1. วางไฟล์ `.msi` ใน file share ที่ทุกเครื่องอ่านได้
2. **Group Policy Management** → New GPO
3. **Computer Configuration → Policies → Software Settings → Software installation**
4. New Package → ชี้ไปที่ `\\fileserver\glpi\GLPI-Agent-1.7.3-x64.msi`
5. Advanced → tab Modifications → เพิ่ม `.mst` (transform file) ที่ปรับค่า SERVER/TAG
6. Apply GPO กับ OU เป้าหมาย → reboot เครื่องลูก

ทางเลือก: ใช้ Intune / SCCM / PSExec แทนได้

### 1.5 ตำแหน่งไฟล์สำคัญบน Windows

| ไฟล์ | ที่ตั้ง |
|---|---|
| Config | `C:\Program Files\GLPI-Agent\etc\agent.cfg` |
| Config plugin | `C:\Program Files\GLPI-Agent\etc\conf.d\` |
| Log | `C:\Program Files\GLPI-Agent\var\` |
| Inventory cache | `C:\Program Files\GLPI-Agent\var\` |
| Service name | `GLPI-Agent` |

---

## ขั้นที่ 2 — ติดตั้ง GLPI Agent บน Linux

### 2.1 Debian / Ubuntu

```bash
# 1) ติดตั้ง agent หลัก
sudo apt-get update
sudo apt-get install -y glpi-agent

# 2) ติดตั้ง task เสริมตามฟังก์ชันที่ต้องการ
sudo apt-get install -y \
    glpi-agent-task-network \
    glpi-agent-task-deploy \
    glpi-agent-task-collect \
    glpi-agent-task-esx
```

หรือถ้า distro version ไม่มี / version เก่า — ใช้ deb จาก GitHub release:
```bash
wget https://github.com/glpi-project/glpi-agent/releases/download/1.7.3/glpi-agent_1.7.3-1_all.deb
sudo apt install ./glpi-agent_1.7.3-1_all.deb
```

### 2.2 RHEL / CentOS / Rocky

```bash
sudo dnf install -y epel-release
sudo dnf install -y glpi-agent \
    glpi-agent-task-network \
    glpi-agent-task-deploy \
    glpi-agent-task-collect
```

### 2.3 ตั้งค่า config

แก้ไฟล์ `/etc/glpi-agent/agent.cfg`:

```ini
# server URL — ห้ามลืม trailing slash
server = http://192.168.99.20:7764/

# tag (ผูกกับ entity)
tag = PHO-LINUX-SERVER

# log level
logger = syslog
logfile = /var/log/glpi-agent/agent.log

# task ที่ enable
no-task = none

# https proxy (ถ้ามี)
# proxy = http://proxy.local:3128

# ความถี่ส่ง inventory (วินาที) — default 24 ชม.
delaytime = 86400

# port HTTP daemon (ใช้รับคำสั่งจาก server)
httpd-trust = 192.168.99.20
httpd-port = 62354
```

### 2.4 Enable + Start Service

```bash
sudo systemctl enable --now glpi-agent
sudo systemctl status glpi-agent

# trigger inventory ทันที (ไม่รอ delaytime)
sudo systemctl start glpi-agent-inventory.timer
sudo glpi-agent --server http://192.168.99.20:7764/ --debug
```

### 2.5 ตำแหน่งไฟล์สำคัญบน Linux

| ไฟล์ | ที่ตั้ง |
|---|---|
| Config | `/etc/glpi-agent/agent.cfg` |
| Plugin config | `/etc/glpi-agent/conf.d/` |
| Log | `/var/log/glpi-agent/` |
| Cache | `/var/lib/glpi-agent/` |
| Systemd unit | `/lib/systemd/system/glpi-agent.service` |
| Timer | `glpi-agent-inventory.timer`, `glpi-agent-netdiscovery.timer`, ... |

---

## ขั้นที่ 3 — ติดตั้ง GLPI Agent บน macOS

```bash
# Download .pkg จาก release page → install ด้วย GUI หรือ CLI
sudo installer -pkg GLPI-Agent-1.7.3.pkg -target /

# config
sudo nano /Applications/GLPI-Agent.app/Contents/Resources/etc/agent.cfg
# (ใส่ server, tag เหมือน Linux)

# load launchd
sudo launchctl load -w /Library/LaunchDaemons/org.glpi-project.glpi-agent.plist

# trigger run
sudo /Applications/GLPI-Agent.app/Contents/MacOS/glpi-agent \
    --server http://192.168.99.20:7764/ --debug
```

---

## ขั้นที่ 4 — ตั้งค่า Task แต่ละแบบ

### 4.1 Inventory (basic — scan ตัวเอง)

ทำงาน automatic หลังติดตั้ง — ไม่ต้องตั้งเพิ่ม
ตรวจผล: **Assets → Computers** → เจอเครื่องนั้น

ถ้าต้อง trigger ด้วยมือ:
```bash
# Linux
sudo glpi-agent --debug

# Windows (PowerShell)
& "C:\Program Files\GLPI-Agent\perl\bin\glpi-agent.bat" --debug
```

### 4.2 NetDiscovery (สแกน IP range)

ใช้ scan หาอุปกรณ์ในวง LAN

**ฝั่ง Server**:
1. **Administration → Inventory → Network → Discovery jobs** → กด **+**
2. กรอก:
   - **Name**: `Discovery-LAN-สสจ`
   - **IP Range**: `192.168.1.1-192.168.1.254`
   - **SNMP Credentials**: เลือก credential ที่สร้างไว้ (ดูข้อ 4.3)
   - **Agent**: เลือก agent ที่จะใช้ scan (ปกติเลือก agent ที่อยู่ในวง LAN เดียวกับเป้าหมาย)
3. Save → กด **Force run**

ผลลัพธ์: **Administration → Inventory → Network → Discovered devices** จะเห็นรายการอุปกรณ์ที่เจอ → import เข้าระบบเป็น asset

### 4.3 SNMP Credentials

**Setup → Network inventory → SNMP authentication** → กด **+**

ตัวอย่างสำหรับ SNMPv2c:
- **Name**: `public-readonly`
- **SNMP version**: `2c`
- **Community**: `public` (หรือ string ที่ network admin ตั้งไว้)

ตัวอย่างสำหรับ SNMPv3:
- **Name**: `glpi-snmpv3`
- **SNMP version**: `3`
- **Username**: `glpiuser`
- **Authentication**: `SHA` + password
- **Privacy**: `AES` + password

### 4.4 NetInventory (สแกนเชิงลึกอุปกรณ์ network)

หลัง NetDiscovery เจออุปกรณ์แล้ว → ตั้ง NetInventory job เพื่อ scan รายละเอียด:

1. **Administration → Inventory → Network → Network inventory jobs** → **+**
2. **Targets**: เลือกอุปกรณ์ที่เจอจาก discovery
3. **SNMP Credentials**: ใช้ตัวเดียวกัน
4. **Agent**: เลือก agent
5. Schedule: `daily`
6. Save → Force run

GLPI จะดึง: interfaces, MAC addresses, VLAN, port status, neighbor (LLDP/CDP), uptime, model

### 4.5 ESX (สแกน VMware)

1. **Administration → Inventory → ESX** → **+**
2. กรอก:
   - **Host**: IP/hostname ของ ESXi/vCenter
   - **Username**: read-only account
   - **Password**: รหัส
3. Agent: เลือก agent ที่ network ถึง ESXi ได้ (port 443)
4. Force run → ดูที่ **Assets → Virtualizations**

### 4.6 Collect (เก็บไฟล์ / registry)

ใช้เก็บข้อมูลพิเศษที่ inventory ปกติไม่เก็บ — เช่น license key, registry value

1. **Administration → Inventory → Collect** → **+ New job**
2. ตั้ง:
   - **Name**: `Collect-Office-License`
   - **Targets**: agent groups
   - **What to collect**:
     - File content (path + regex)
     - Folder listing
     - Registry key (Windows)
     - Run command (output)
     - WMI query
3. Run → ผลเก็บใน **Tools → Inventory data**

ตัวอย่าง: ดึง license MS Office จาก registry
- Type: Registry
- Hive: `HKEY_LOCAL_MACHINE`
- Key: `SOFTWARE\Microsoft\Office\16.0\Registration`
- Value: `DigitalProductID`

### 4.7 Deploy (ส่ง package ไปติดตั้ง)

1. **Administration → Inventory → Software deployment → Packages** → **+**
2. สร้าง package:
   - **Name**: `Install-7Zip-23.01`
   - **Files**: upload `7z2301-x64.msi`
   - **Actions**:
     - check: file exists `C:\Program Files\7-Zip\7z.exe` → skip
     - cmd: `msiexec /i 7z2301-x64.msi /quiet`
     - retCheck: ok = 0
3. **Deployment jobs** → **+**:
   - **Targets**: agent group / computers
   - **Package**: เลือก
   - Schedule: now / daily / weekly
4. Force run → ตรวจผลใน job log

> **คำเตือน**: deploy ส่ง command ที่ run ด้วยสิทธิ์ SYSTEM/root — ทดสอบบนเครื่อง pilot ก่อนเสมอ

### 4.8 Wake-On-LAN

ปลุกเครื่องที่ปิด เพื่อให้ inventory/deploy ทำงาน:

1. ตรวจ BIOS เปิด **WoL** ของเครื่องเป้าหมาย
2. **Administration → Inventory → Wake on LAN** → **+ Job**
3. **Targets**: computers
4. **Agent**: agent ที่อยู่ vlan เดียวกับเป้า (ส่ง magic packet broadcast)
5. Schedule

### 4.9 RemoteInventory (สแกนเครื่อง Linux/Windows ที่ไม่ลง agent)

ใช้ agent ตัวเดียว scan เครื่องอื่นผ่าน SSH (Linux) / WinRM (Windows):

```bash
# จาก agent บน Linux scan host อื่น
sudo glpi-agent \
    --remote=ssh://glpi:password@192.168.1.50/ \
    --server=http://192.168.99.20:7764/
```

หรือตั้งใน config:
```ini
remote = ssh://user:pass@host1/ ssh://user:pass@host2/ winrm://user:pass@host3/
```

---

## ขั้นที่ 5 — Verify ปลายทาง

หลังติดตั้ง agent เสร็จ ตรวจ 3 จุด:

### 5.1 ที่เครื่องลูก

```bash
# Linux
sudo systemctl status glpi-agent
sudo journalctl -u glpi-agent -f

# Windows (PowerShell as Admin)
Get-Service GLPI-Agent
Get-Content "C:\Program Files\GLPI-Agent\var\glpi-agent.log" -Tail 50
```

### 5.2 ที่ GLPI Server

- **Administration → Agents** → ต้องเห็น agent ขึ้นมา + last contact ใหม่
- **Assets → Computers** → ต้องเจอ asset ของเครื่องที่ติดตั้ง agent

### 5.3 ทดสอบ trigger run จาก server

ที่หน้า agent ใน GLPI กดปุ่ม **Force inventory** → ตรวจ log เครื่องลูกว่ามี request เข้ามา

---

## Tag-based Entity Mapping

ผูก agent กับ entity อัตโนมัติด้วย tag:

1. **Setup → General → Inventory** → ตรงช่อง **Default entity** ตั้ง logic
2. หรือ **Administration → Rules → Rules for assigning an item to an entity**:
   - condition: `_itemtype = Computer` AND `tag contains 'PHO-FIN'`
   - action: `Entity = สสจ.จังหวัด > กลุ่มงานการเงิน`

agent ที่ถูก tag ด้วย `PHO-FIN-XXX` จะเข้า entity ปลายทางอัตโนมัติ

---

## Schedule (Cron บนฝั่ง Server)

ฝั่ง server ต้องมี cron run task เพื่อ:
- ประมวลผล inventory ที่ agent ส่งมา
- trigger NetDiscovery / Deploy / Collect ตาม schedule

ใน docker compose ใส่ external cron (ดูข้อ 5 ของ `05-notification.md` สำหรับวิธี setup cron CLI)

ตรวจที่ **Setup → Automatic actions** ว่า task เหล่านี้ทำงาน:
- `inventory`
- `RunQueuedTask` (จาก plugin Inventory)
- `tasksessions`
- `cleantemp`

---

## Troubleshooting

| อาการ | สาเหตุ | วิธีแก้ |
|---|---|---|
| Agent ติดตั้งแล้วไม่ขึ้นใน GLPI | server URL ผิด / firewall block / SSL cert ผิด | ตรวจ log: `glpi-agent --debug --debug --debug --server http://...` |
| `unable to send` HTTP 401 | basic_auth ผิด / token หมดอายุ | ตรวจ `etc/agent.cfg` field `user/password/oauth-token` |
| Inventory ขึ้นช้า / ไม่ตรงเวลา | delaytime สูง / cron server ไม่รัน | trigger ด้วยมือ: `glpi-agent --debug` |
| NetDiscovery ไม่เจออุปกรณ์ | SNMP community ผิด / firewall block UDP 161 | ทดสอบ: `snmpwalk -v2c -c public <ip> 1.3.6.1.2.1.1` |
| Deploy job stuck | agent ไม่ pull / timeout | เพิ่ม `httpd-port` open ที่ firewall เครื่องลูก |
| ESX scan fail SSL | cert ของ ESXi self-signed | เพิ่ม `no-ssl-check = 1` ใน config |
| Agent log เต็มดิสก์ | logger = file ไม่ rotate | logrotate ที่ `/etc/logrotate.d/glpi-agent` (Linux) |

### คำสั่ง debug ที่ใช้บ่อย

```bash
# Run inventory manually โชว์ output
sudo glpi-agent --debug --debug --debug

# ดูว่าจะส่งอะไร (ไม่ส่งจริง)
sudo glpi-agent --no-task-deploy --no-task-collect --debug --no-httpd

# ส่ง inventory แล้วเห็น raw XML
sudo glpi-agent --debug --logger Stderr 2>&1 | less

# ตรวจ task ที่ enable
glpi-agent --list-tasks
```

---

## Best Practice

- **เริ่มจาก pilot 5-10 เครื่อง** — ตรวจให้ data ถูกต้องก่อนค่อย deploy ทั้งองค์กร
- **ใช้ tag แบ่ง entity** ตั้งแต่ติดตั้ง — ประหยัดเวลาจัด asset ทีหลัง
- **เปิดเฉพาะ task ที่ใช้** — ปิด deploy/collect ถ้าไม่ใช้ (ลด attack surface)
- **HTTPS เสมอ** — agent ส่งข้อมูล hardware ละเอียด อย่าให้ดักได้
- **ตั้ง access rule ที่ network**: agent → server เฉพาะ port 7764 / 443
- **Backup config ของ agent** ก่อน upgrade version
- **Schedule NetDiscovery / NetInventory ห่าง ๆ** (สัปดาห์ละครั้ง) — กัน network โหลด
- **Deploy ทดสอบบน VM ก่อน** — บั๊กของ command silent install อาจล็อค user logout

---

## ลิงก์อ้างอิง

- เอกสาร official: <https://glpi-agent.readthedocs.io/>
- Source / Releases: <https://github.com/glpi-project/glpi-agent>
- Forum: <https://forum.glpi-project.org/>
- Plugin GLPI Inventory: <https://plugins.glpi-project.org/#/plugin/glpiinventory>
