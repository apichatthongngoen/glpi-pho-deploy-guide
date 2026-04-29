# คู่มือการติดตั้งและใช้งาน GLPI เบื้องต้น สำหรับ สสจ

เอกสารนี้ใช้สอนการ deploy ระบบ **GLPI** (IT Service Management / Asset & Helpdesk) ด้วย **Docker Compose**
พร้อมแนวทางใช้งานเบื้องต้นภายในสำนักงานสาธารณสุขจังหวัด

> ต้นแบบ: ระบบ GLPI ที่ใช้งานจริงแล้วที่ รพ.กำแพงเพชร 


---

## สารบัญ

1. [ภาพรวม GLPI](#1-ภาพรวม-glpi)
2. [Prerequisites — สิ่งที่ต้องเตรียม](#2-prerequisites)
3. [ติดตั้ง Docker Engine](#3-ติดตั้ง-docker-engine)
4. [Deploy GLPI ด้วย Docker Compose](#4-deploy-glpi)
5. [ตั้งค่าครั้งแรกผ่าน Web Installer](#5-web-installer)
6. [งานความปลอดภัยที่ต้องทำทันทีหลังติดตั้ง](#6-งานความปลอดภัย)
7. [การใช้งานเบื้องต้น](#7-การใช้งานเบื้องต้น)
8. [การสำรองข้อมูล (Backup)](#8-backup)
9. [การอัปเดต GLPI](#9-update)
10. [Troubleshooting](#10-troubleshooting)
11. [ภาคผนวก](#11-ภาคผนวก)

---

## 1. ภาพรวม GLPI

**GLPI** (Gestionnaire Libre de Parc Informatique) เป็นซอฟต์แวร์ open-source ที่ใช้บริหารงาน IT ในองค์กร ครอบคลุม:

- **Asset Management** — ทะเบียนทรัพย์สิน IT (เครื่องคอมฯ, จอ, เครื่องพิมพ์, อุปกรณ์เครือข่าย ฯลฯ)
- **Helpdesk / Ticket** — ระบบรับแจ้งปัญหา / ติดตามงาน
- **CMDB** — ผังความสัมพันธ์ของอุปกรณ์และระบบ
- **Knowledge Base** — คลังความรู้ภายใน
- **Project / Contract / License** — ติดตามโครงการ สัญญา และ license ซอฟต์แวร์

**ทำไมเลือก GLPI**
- ใช้ฟรี (open-source GPL)
- รองรับภาษาไทยใน UI
- มี plugin มากมาย (FusionInventory, Formcreator, Reports ฯลฯ)
- มี community ใหญ่ มี official Docker image

**สถาปัตยกรรมที่จะติดตั้งในเอกสารนี้**

```
┌─────────────────── Docker host (Ubuntu) ───────────────────┐
│                                                            │
│   ┌───────────────┐         ┌──────────────────┐           │
│   │  glpi (PHP)   │ ──────> │  db (MariaDB)    │           │
│   │  port 80      │         │  port 3306       │           │
│   └───────┬───────┘         └──────────────────┘           │
│           │                                                │
│           │ host port 7764                                 │
└───────────┼────────────────────────────────────────────────┘
            ▼
       Browser ของผู้ใช้  (http://<server-ip>:7764)
```

---

## 2. Prerequisites

### 2.1 Hardware (ขั้นต่ำ)

| รายการ | ขั้นต่ำ | แนะนำ |
|---|---|---|
| CPU | 2 vCPU | 4 vCPU |
| RAM | 4 GB | 8 GB |
| Disk | 40 GB | 100 GB (เผื่อ asset/log/backup) |

### 2.2 Software

- **OS**: Ubuntu 22.04 LTS หรือ Debian 12 (เอกสารนี้ใช้ Ubuntu เป็นตัวอย่าง)
- **Docker Engine** v24+ พร้อม Docker Compose plugin v2

### 2.3 Network

- เปิด port `7764/tcp` (inbound) บน firewall ของ server
- มี IP / DNS ที่เครื่องผู้ใช้ภายในจังหวัดเข้าถึงได้
- (ถ้าจะส่งอีเมลแจ้งเตือน) เตรียม SMTP relay ของ สสจ

### 2.4 บัญชีผู้ใช้

- มี user ที่ `sudo` ได้บนเครื่อง server
- (แนะนำ) ปิด root login ทาง SSH หลังตั้งค่าเสร็จ

---

## 3. ติดตั้ง Docker Engine

(ข้ามได้ ถ้าเครื่อง server มี Docker อยู่แล้ว)

```bash
# 1) อัปเดตระบบและติดตั้ง dependency
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg

# 2) เพิ่ม GPG key และ repository ของ Docker
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
  sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# 3) ติดตั้ง Docker Engine + Compose plugin
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io \
  docker-buildx-plugin docker-compose-plugin

# 4) เพิ่มผู้ใช้ปัจจุบันเข้า group docker (ไม่ต้อง sudo ทุกครั้ง)
sudo usermod -aG docker $USER
newgrp docker

# 5) ทดสอบ
docker run --rm hello-world
docker compose version
```

---

## 4. Deploy GLPI

### 4.1 เตรียมโฟลเดอร์ติดตั้ง

ติดตั้งภายใต้ home ของผู้ใช้ที่ใช้งาน Docker — ไม่ต้องใช้ `sudo` และไม่ต้องสร้างโฟลเดอร์นอก home:

```bash
mkdir -p ~/glpi_server
cd ~/glpi_server
```

### 4.2 คัดลอกไฟล์ตัวอย่างจากชุดติดตั้ง

นำไฟล์ทั้งหมดในโฟลเดอร์ `install/` ของชุดเอกสารนี้มาวางที่ `~/glpi_server/` ให้ได้โครงสร้าง:

```
~/glpi_server/
├── docker-compose.yml
├── .env.example
├── custom-config.ini
└── storage/
    └── glpi/
```

### 4.3 ตั้งค่ารหัสผ่านฐานข้อมูล

```bash
cp .env.example .env
nano .env
```

แก้ทั้ง 2 รหัสให้แข็งแรง (ไม่น้อยกว่า 16 ตัวอักษร, ผสมพิมพ์ใหญ่/เล็ก/ตัวเลข/อักขระพิเศษ):

```env
DB_ROOT_PASSWORD=<ตั้งให้แข็งแรง_อย่าใช้ค่า default>
GLPI_DB_NAME=glpi
GLPI_DB_USER=glpi
GLPI_DB_PASSWORD=<ตั้งให้แข็งแรง_อย่าใช้ค่า default>
```

> เก็บไฟล์ `.env` ไว้เป็นความลับ (อย่า commit ขึ้น git)

### 4.4 สั่งให้ระบบทำงาน

```bash
# สร้างโฟลเดอร์เก็บข้อมูล
mkdir -p storage/glpi storage/db

# Start
docker compose up -d

# ดูสถานะ
docker compose ps

# ดู log (ออกด้วย Ctrl+C)
docker compose logs -f glpi
```

หาก container ทั้ง 2 ตัวขึ้นสถานะ `running` (และ `db` เป็น `healthy`) ถือว่า deploy สำเร็จ ไปขั้นตอนถัดไป

---

## 5. Web Installer

> **หมายเหตุ**: `docker-compose.yml` ในชุดนี้ส่งค่า `GLPI_DB_*` ให้ container `glpi` อยู่แล้ว
> image `glpi/glpi:latest` จะตรวจว่าฐานข้อมูลยังว่างและ **รัน installer ให้อัตโนมัติ** ตั้งแต่ตอน `docker compose up -d`
> ดังนั้นเมื่อเปิด `http://<server-ip>:7764` ครั้งแรกจะเข้าหน้า **Login ทันที** โดย *ไม่มี* wizard เลือกภาษา/กรอก DB
>
> ตรวจสอบจาก log ได้ว่าเสร็จแล้วจริง:
> ```bash
> docker compose logs glpi | grep -i install
> # ต้องเห็น: GLPI installation completed successfully!
> ```

ถ้าระบบ auto-install สำเร็จแล้ว ให้ข้ามไปทำขั้นตอนที่ 6 ได้เลย (เปลี่ยนรหัส default + ลบ install.php)
ล็อกอินครั้งแรกด้วย `glpi / glpi`

<details>
<summary>ถ้าต้องการเห็น Web Installer wizard (สำหรับสอน flow แบบ manual)</summary>

ลบ env `GLPI_DB_*` จาก service `glpi` ใน `docker-compose.yml` แล้วรีเซ็ต:

```bash
docker compose down -v        # ⚠️ ลบ DB เก่าทั้งหมด
docker compose up -d
```

จากนั้นเปิด `http://<server-ip>:7764` แล้วทำตาม wizard:

1. เลือกภาษา **ไทย** → กดถัดไป
2. ยอมรับ License (GPL v3)
3. เลือก **"ติดตั้ง"** (ไม่ใช่ Upgrade)
4. ตรวจสอบ environment — ทุกบรรทัดต้องเป็น **OK** (สีเขียว)
5. กรอกข้อมูลฐานข้อมูล:
   - **SQL server (host)**: `db`
   - **SQL user**: ตามค่า `GLPI_DB_USER` ใน `.env` (ค่า default = `glpi`)
   - **SQL password**: ตามค่า `GLPI_DB_PASSWORD` ใน `.env`
6. หน้าถัดไปเลือก database `glpi` → **Continue**
7. รอระบบสร้างตาราง → ขึ้นหน้า **Installation done** ถือว่าเสร็จ

</details>

> หลังติดตั้งเสร็จ (ไม่ว่าจะ auto หรือ manual) ให้ไปทำขั้นตอนที่ 6 ทันที **อย่าเพิ่งให้ผู้ใช้ทั่วไปเข้าใช้งาน** เพราะยังมีบัญชี default รหัสง่ายค้างอยู่

---

## 6. งานความปลอดภัย

GLPI สร้างบัญชีทดสอบ 4 ตัวมาให้พร้อมใช้งาน — **ทั้งหมดต้องถูกจัดการก่อนเปิดให้ใช้งานจริง**

| Username | Password | สิทธิ์ | ต้องทำ |
|---|---|---|---|
| `glpi` | `glpi` | Super-admin | **เปลี่ยนรหัสทันที** |
| `tech` | `tech` | Technician | เปลี่ยนรหัส หรือ disable |
| `normal` | `normal` | Normal user | เปลี่ยนรหัส หรือ disable |
| `post-only` | `postonly` | Self-service (เปิด ticket อย่างเดียว) | เปลี่ยนรหัส หรือ disable |

### 6.1 เปลี่ยนรหัส / ปิดบัญชี default

1. Login ด้วย `glpi/glpi`
2. ไป **Administration → Users**
3. คลิกแต่ละบัญชี → ตั้งรหัสใหม่ หรือเปลี่ยนสถานะเป็น **Inactive**

### 6.2 ลบไฟล์ install.php

```bash
docker compose exec glpi rm /var/www/glpi/install/install.php
```

ถ้าไม่ลบ จะมีคำเตือนสีแดงค้างอยู่ที่หน้าแรกเสมอ

### 6.3 ตั้งค่าทั่วไป

ไป **Setup → General**:
- **URL of the application**: `http://<server-ip>:7764` (หรือ FQDN ถ้ามี)
- **Default language**: ภาษาไทย
- **Default time zone**: Asia/Bangkok

> หาก dropdown timezone ว่างเปล่า ให้ run คำสั่งนี้แล้ว refresh
> (image `glpi/glpi:latest` มักโหลดตาราง timezone ให้ตั้งแต่ตอน auto-install อยู่แล้ว — ขั้นนี้ไว้ใช้กรณีตาราง `time_zone_name` ว่าง):
> ```bash
> # โหลดค่ารหัสผ่านจาก .env เข้า shell ก่อน (ครั้งเดียวต่อ session)
> set -a; . ./.env; set +a
>
> docker compose exec db mariadb-tzinfo-to-sql /usr/share/zoneinfo | \
>   docker compose exec -T db mariadb -uroot -p"$DB_ROOT_PASSWORD" mysql
> ```

---

## 7. การใช้งานเบื้องต้น

แต่ละหัวข้อแยกออกเป็นไฟล์ย่อยใน `docs/usage/` เพื่อใช้สอนทีละบทได้สะดวก:

| # | หัวข้อ | ไฟล์ | สรุป |
|---|---|---|---|
| 7.1 | โครงสร้าง Entity (หน่วยงาน) | [docs/usage/01-entity.md](docs/usage/01-entity.md) | แบ่งขอบเขตการมองเห็นข้อมูลตามหน่วยงาน |
| 7.2 | User & Group | [docs/usage/02-user-group.md](docs/usage/02-user-group.md) | สร้างผู้ใช้ / กลุ่ม / profile / LDAP sync |
| 7.3 | Asset Management | [docs/usage/03-asset.md](docs/usage/03-asset.md) | ทะเบียน IT, CSV import, รวม overview ของ GLPI Agent |
| 7.4 | Ticket / Helpdesk | [docs/usage/04-ticket.md](docs/usage/04-ticket.md) | workflow รับแจ้ง, SLA, template, mass action |
| 7.5 | Notification | [docs/usage/05-notification.md](docs/usage/05-notification.md) | SMTP, template ภาษาไทย, cron |
| 7.6 | GLPI Agent (เครื่องลูก) | [docs/usage/06-glpi-agent.md](docs/usage/06-glpi-agent.md) | ติดตั้ง full ฟังก์ชัน Win/Linux/macOS + NetDiscovery/Deploy/Collect/ESX/WoL |

**ลำดับที่แนะนำให้สอน**: 7.1 → 7.2 → 7.3 → 7.4 → 7.5 → 7.6
(7.6 เป็นบทขั้นสูง — เรียนหลังจากเข้าใจ asset/entity แล้ว เพราะ agent ส่งข้อมูลเข้ามาที่ entity ตาม tag)

---

## 8. Backup

ควร backup ทั้ง 2 ส่วน:
- **ฐานข้อมูล** (ตาราง, การตั้งค่า, ticket, asset)
- **storage/glpi** (ไฟล์แนบ ticket, plugin, config key)

### 8.1 สคริปต์ backup รายวัน (ตัวอย่าง)

วางสคริปต์ที่ `~/glpi_server/backup.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$HOME/glpi_server"

DATE=$(date +%F)
BACKUP_DIR="$HOME/glpi_backups"
mkdir -p "$BACKUP_DIR"

# โหลดค่า DB_ROOT_PASSWORD จาก .env
set -a; . ./.env; set +a

# 1) Dump database
docker compose exec -T db mariadb-dump \
  -uroot -p"$DB_ROOT_PASSWORD" \
  --single-transaction --quick "$GLPI_DB_NAME" \
  | gzip > "$BACKUP_DIR/glpi-db-$DATE.sql.gz"

# 2) Tar storage (ไฟล์แนบ + plugin)
tar czf "$BACKUP_DIR/glpi-files-$DATE.tar.gz" storage/glpi

# 3) ลบไฟล์เก่ากว่า 30 วัน
find "$BACKUP_DIR" -name 'glpi-*' -mtime +30 -delete
```

ทำให้รันได้แล้วตั้ง cron (ใช้ user crontab — ไม่ต้อง `sudo` เพราะติดตั้งใน home):

```bash
chmod +x ~/glpi_server/backup.sh
crontab -e
# เพิ่มบรรทัดนี้ — รันทุกวันเวลา 02:00
0 2 * * * $HOME/glpi_server/backup.sh >> $HOME/glpi_backups/backup.log 2>&1
```

### 8.2 การ Restore

```bash
cd ~/glpi_server

# 1) หยุด glpi (ปล่อย db ทำงาน)
docker compose stop glpi

# 2) restore database
gunzip -c ~/glpi_backups/glpi-db-YYYY-MM-DD.sql.gz | \
  docker compose exec -T db mariadb -uroot -p"$DB_ROOT_PASSWORD" "$GLPI_DB_NAME"

# 3) restore files
tar xzf ~/glpi_backups/glpi-files-YYYY-MM-DD.tar.gz

# 4) start
docker compose start glpi
```

---

## 9. Update

```bash
cd ~/glpi_server
docker compose pull         # ดึง image ใหม่
docker compose up -d        # restart container ที่มีการเปลี่ยนแปลง
docker compose logs -f glpi
```

หาก major version ขึ้น GLPI จะแสดงหน้า migration — ทำตามขั้นตอนใน UI หรือใช้คำสั่ง:

```bash
docker compose exec glpi php bin/console db:update --no-interaction
```

> **ก่อน update เสมอ**: backup ทั้ง DB และ storage ก่อน

---

## 10. Troubleshooting

| อาการ | สาเหตุที่พบบ่อย | วิธีแก้ |
|---|---|---|
| เปิด `http://<ip>:7764` แล้วไม่ขึ้น | container ยังไม่พร้อม / firewall block | `docker compose ps` / `docker compose logs glpi` / เปิด port 7764 |
| **DB connection failed** ในหน้า installer | กรอก host/user/password ผิด | host ต้องเป็น `db` ไม่ใช่ `localhost` หรือ IP ของเครื่อง |
| `db` ติด `unhealthy` | ตั้งรหัสใน `.env` ไม่ตรง / volume เก่าค้าง | ถ้าเพิ่งเริ่ม: `docker compose down -v` แล้ว `up -d` ใหม่ (จะลบ DB เก่า) |
| Permission denied ใน `storage/glpi` | UID ของ container (www-data = 33) เขียนไม่ได้ | `sudo chown -R 33:33 storage/glpi` |
| Port 7764 ชน | มี service อื่นใช้ port อยู่ | แก้ `ports:` ใน `docker-compose.yml` เป็น port อื่น |
| หน้าแรกขึ้นเตือน "install.php exists" | ลืมลบไฟล์หลังติดตั้ง | ดูข้อ 6.2 |
| Plugin ติดตั้งผ่าน Marketplace ไม่ได้ | container ออก internet ไม่ได้ | ตรวจ DNS/proxy ของ Docker host |
| Cron job ของ GLPI ไม่ทำงาน | ไม่ได้ตั้ง external cron | Setup → General → Run cron from CLI |

### คำสั่งที่ใช้ตรวจระบบบ่อย

```bash
# สถานะ container
docker compose ps

# log แบบ realtime
docker compose logs -f glpi
docker compose logs -f db

# เข้า shell ใน container
docker compose exec glpi bash
docker compose exec db bash

# ตรวจสอบเชื่อม DB ภายใน
docker compose exec glpi php -r "new PDO('mysql:host=db;dbname=glpi','glpi','<pw>');"
```

---

## 11. ภาคผนวก

### 11.1 Plugin แนะนำ (ติดตั้งผ่าน Marketplace ใน UI)

| Plugin | ใช้ทำอะไร |
|---|---|
| **FusionInventory / GLPI Agent** | สแกน inventory จากเครื่อง client อัตโนมัติ |
| **Formcreator** | สร้างฟอร์มแจ้งซ่อมแบบ custom สำหรับ self-service |
| **Reports** | สร้างรายงานเพิ่มเติมที่ไม่มีในแกน |
| **Data Injection** | นำเข้า asset/user จาก CSV |
| **More Ticket** | ขยายความสามารถของ ticket (template, mass action) |

### 11.2 คำศัพท์ที่ควรรู้

- **Entity** — หน่วยงานสำหรับแบ่งสิทธิ์การมองเห็น
- **Profile** — บทบาท (Super-Admin / Admin / Supervisor / Technician / Self-Service)
- **Asset** — ทรัพย์สิน IT
- **Ticket** — ใบแจ้ง/รับเรื่อง
- **CMDB** — Configuration Management Database (ผังความสัมพันธ์ของอุปกรณ์)
- **ITIL Category** — หมวดหมู่ของเรื่องตามมาตรฐาน ITIL

### 11.3 ลิงก์อ้างอิง

- เอกสาร official: <https://glpi-project.org/documentation/>
- Docker image: <https://hub.docker.com/r/glpi/glpi>
- Source: <https://github.com/glpi-project/glpi>
- Marketplace plugin: <https://plugins.glpi-project.org/>

### 11.4 Checklist สำหรับวันสอน

ก่อนวันสอน:
- [ ] เตรียม VM ทดสอบให้ผู้เรียน (1 VM ต่อทีม)
- [ ] เตรียมไฟล์ใน `install/` ใส่ USB / cloud drive
- [ ] ตรวจ network — port 7764 เปิดได้
- [ ] (ถ้าทำได้) ติดตั้ง Docker บน VM ไว้ก่อน เพื่อประหยัดเวลา

ระหว่างสอน:
- [ ] Section 1–4 (ติดตั้ง) — เน้น hands-on
- [ ] Section 5–6 (post-install + security) — สำคัญมาก ห้ามข้าม
- [ ] Section 7 (ใช้งาน) — ให้ผู้เรียนสร้าง entity / user / asset / ticket จริง 1 ชุด
- [ ] Section 8 (backup) — สาธิตการ dump + restore

หลังสอน:
- [ ] ส่งไฟล์ `install/` + README นี้ให้ผู้เรียน
- [ ] นัดติดตามผล 2 สัปดาห์หลังติดตั้งจริง
