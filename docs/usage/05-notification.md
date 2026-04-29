# Notification — แจ้งเตือนทางอีเมล

> ตั้ง SMTP เพื่อให้ GLPI ส่งอีเมลอัตโนมัติเมื่อมีเหตุการณ์ (สร้าง ticket / มอบหมาย / ปิดงาน / ใกล้ครบ SLA)

## ทำไมควรเปิด Notification

- ผู้แจ้งทราบทันทีว่า ticket ถูกรับและมอบหมายให้ใคร
- Technician ได้รับ email เมื่อมี ticket ใหม่ถูก assign
- หัวหน้าทีมรู้ทันทีเมื่อ ticket ใกล้เกิน SLA
- ผู้บริหาร subscribe สรุปรายวัน/สัปดาห์ได้

## เตรียม SMTP ก่อน

ขอข้อมูลจากทีม Network/IT ของ สสจ:

| ค่า | ตัวอย่าง |
|---|---|
| SMTP host | `smtp.pho.example` หรือ `smtp.gmail.com` |
| Port | `25` (plain) / `587` (STARTTLS) / `465` (SMTPS) |
| Encryption | None / TLS / SSL |
| Username | `glpi-noreply@pho.example` |
| Password | (รหัสของ user หรือ app password) |
| From address | `glpi-noreply@pho.example` |

> **แนะนำ**: ตั้งบัญชี mail แยกชื่อ `glpi-noreply` หรือ `helpdesk-noreply` — ห้ามใช้บัญชีส่วนตัวของ admin

## ขั้นตอนตั้งค่า

### 1. เปิดใช้งาน Notifications

1. **Setup → Notifications → Notifications**
2. ติ๊ก **Enable followups** = Yes
3. ติ๊ก **Enable notifications via email** = Yes
4. กด **Save**

### 2. ตั้ง SMTP

1. **Setup → Notifications → Email followups configuration**
2. กรอก:
   - **Mail server**: hostname SMTP
   - **Server port**: ตามที่ provider ใช้
   - **Connection options**:
     - `MAIL` — ปกติ ไม่ใช้ encryption
     - `SMTPS` — ใช้ SSL ที่ port 465
     - `TLS` — ใช้ STARTTLS ที่ port 587 (แนะนำ)
   - **Login (username)**: บัญชี SMTP
   - **Password**: รหัส
   - **Email signature**: ลายเซ็น default (เช่น "ทีม IT สสจ.จังหวัด")
   - **Administrator email** / **Administrator name**: ผู้ดูแลระบบ
   - **From email** / **From name**: address ที่จะปรากฏในช่อง From
   - **Reply-To email**: ปกติเว้นว่าง (ใช้ From) หรือใส่ helpdesk address
3. กด **Save**
4. กด **Send a test email to administrator** → ตรวจว่ามาเข้า inbox

### 3. เปิด Notification Templates ที่ต้องการ

1. **Setup → Notifications → Notifications** (รายการ template)
2. มี template default มาให้เกือบครบทุกเหตุการณ์ — ติ๊กเปิดเฉพาะที่ใช้:

| Template | เมื่อไหร่ที่ส่ง | ใครรับ |
|---|---|---|
| **New ticket** | สร้าง ticket ใหม่ | Requester + Watchers + Assigned tech/group |
| **Update ticket** | มี followup ใหม่ | ทุกคนใน ticket |
| **Ticket closed** | ticket ถูกปิด | Requester |
| **Satisfaction survey** | ปิด ticket แล้วระยะหนึ่ง | Requester |
| **SLA escalation** | ใกล้/เกิน SLA | Assigned tech + supervisor |
| **New task** | มี task ย่อยใน ticket | Assigned ของ task |
| **Recall on tasks** | task ใกล้เลย deadline | Assigned tech |

3. คลิก template → ตรวจ/แก้:
   - **Recipients**: ใครได้รับ
   - **Events**: เปิด/ปิด event ย่อย
   - **Template** (subject + body): ปรับเป็นภาษาไทยได้

### 4. ทดสอบ end-to-end

1. สร้าง ticket ทดสอบ
2. ตรวจ inbox ของ Requester ว่ามี email "Your ticket has been registered" เข้ามา
3. มอบหมายให้ technician ทดสอบ → ตรวจ inbox ของ tech
4. ปิด ticket → ตรวจ email ปิดงาน

## ปรับ Template เป็นภาษาไทย

1. **Setup → Notifications → Notification templates**
2. เลือก template (เช่น `Tickets`)
3. ในแท็บ **Translations** → กด **+** → เลือกภาษา = Thai
4. กรอก subject + body ด้วยตัวแปร placeholder:

ตัวแปรที่ใช้บ่อย:
```
##ticket.id##                — เลขที่ ticket
##ticket.title##             — หัวข้อ
##ticket.url##               — link ตรงไป ticket
##ticket.requester##         — ชื่อผู้แจ้ง
##ticket.assigntousers##     — technician ที่รับงาน
##ticket.status##            — สถานะปัจจุบัน
##ticket.solution.description## — solution
```

ตัวอย่าง subject:
```
[GLPI #####ticket.id##] ##ticket.title##
```

ตัวอย่าง body (HTML):
```html
<p>เรียนคุณ ##ticket.requester##,</p>
<p>เรื่องแจ้งของท่าน <b>##ticket.title##</b> ได้รับการลงทะเบียนแล้ว
หมายเลข <b>#####ticket.id##</b></p>
<p>ติดตามสถานะได้ที่: <a href="##ticket.url##">##ticket.url##</a></p>
<p>--<br>ทีม IT สสจ.จังหวัด</p>
```

## Cron Job ของ Notification

GLPI ส่ง email ผ่าน job `queuednotification` — รันด้วย cron:

- **CLI cron** (แนะนำ — เร็วกว่า) — เพิ่มใน host crontab:
  ```cron
  */1 * * * * docker compose -f $HOME/glpi_server/docker-compose.yml exec -T glpi php bin/console glpi:cron --once >/dev/null 2>&1
  ```
- **Web cron** (default) — ทำงานอัตโนมัติเมื่อมีคนเข้าเว็บ ไม่ต้องตั้งอะไร แต่ delay สูง

ตรวจสถานะที่ **Setup → Automatic actions → queuednotification**

## Troubleshooting Notification

| อาการ | สาเหตุ | วิธีแก้ |
|---|---|---|
| Test email ไม่เข้า | SMTP credential ผิด / firewall block | ลอง `telnet smtp.host 587` จาก container, ดู log ของ glpi |
| Email ติด queue ไม่ส่ง | cron ไม่ทำงาน | ดู Setup → Automatic actions → queuednotification → run manual |
| Email ไปอยู่ junk/spam | SPF/DKIM ของ domain ยังไม่ตั้ง | ตั้ง SPF record ที่ DNS, ใช้ from-address ที่อยู่ใน domain เดียวกับ SMTP |
| ผู้แจ้งบางคนไม่ได้รับ | user ไม่มี email field | เปิด user → กรอก email |

## Best Practice

- **ใช้ TLS เสมอ** — port 587 + STARTTLS หรือ 465 + SMTPS
- **ตั้ง SPF + DKIM ของ domain** — กัน mail ตก spam
- **ปรับ template เป็นภาษาไทย** — ผู้แจ้งทั่วไปอ่านง่าย
- **เปิด Satisfaction survey** — ใช้วัด KPI การให้บริการ
- **อย่าสร้าง notification spam** — เปิดเฉพาะ event ที่ผู้รับสนใจจริง
