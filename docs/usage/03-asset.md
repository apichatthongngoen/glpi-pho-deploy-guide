# Asset Management — การบริหารทะเบียนทรัพย์สิน IT

> ใช้ GLPI เก็บทะเบียนอุปกรณ์ IT ทุกชิ้นในหน่วยงาน — ต่อยอดได้ทั้งงานซ่อม, จัดสรร, ตัดจำหน่าย, ตรวจนับครุภัณฑ์

## ประเภท Asset ที่ใช้บ่อย

เมนู **Assets** มี:

| ประเภท | ตัวอย่าง |
|---|---|
| **Computers** | PC, Notebook, Server |
| **Monitors** | จอภาพ |
| **Network devices** | Switch, Router, Access Point, Firewall |
| **Printers** | เครื่องพิมพ์, เครื่อง multi-function |
| **Phones** | โทรศัพท์ตั้งโต๊ะ, IP phone, มือถือสำนักงาน |
| **Software** | ทะเบียน software + license |
| **Cartridges / Consumables** | ผ้าหมึก, กระดาษ |
| **Racks / PDU / Enclosures** | อุปกรณ์ในห้อง server |

> ถ้าต้องการประเภทพิเศษ (เช่น UPS, IP CAM) ติดตั้ง plugin **GenericObject** เพื่อสร้างชนิดเอง

## เตรียมข้อมูลก่อนเพิ่ม Asset

ตั้งค่าใน **Setup → Dropdowns** ให้พร้อมก่อน เพื่อกรอกฟิลด์ได้ครบ:

- **Locations** — ผังสถานที่ (อาคาร → ชั้น → ห้อง)
- **Manufacturers** — ผู้ผลิต (Dell, HP, Lenovo, Cisco, ...)
- **Models** — รุ่น (แยกตามประเภท: ComputerModel, MonitorModel, ฯลฯ)
- **States** — สถานะ (In production / In stock / In repair / Removed / Reserved)
- **User titles / categories** — ตำแหน่งของ user

## เพิ่ม Asset ทีละชิ้น (ตัวอย่าง: Computer)

1. **Assets → Computers** → กด **+**
2. กรอกฟิลด์หลัก:
   - **Name**: ตั้งตามรหัสภายใน เช่น `KPH-PC-001` หรือ `PHO-NB-2025-007`
   - **Status**: In production / In stock / In repair
   - **Location**: ห้องที่ตั้ง (เลือกจาก dropdown)
   - **Type**: Desktop / Laptop / Server
   - **Manufacturer / Model**: รุ่นและผู้ผลิต
   - **Serial number**: serial จากตัวเครื่อง
   - **Inventory number**: เลขครุภัณฑ์ของหน่วยงาน
   - **User**: ผู้ใช้หลัก (เลือก user ในระบบ)
   - **Group**: หน่วยงานที่ดูแล
   - **Entity**: หน่วยงานเจ้าของ
3. กด **+ Add**

ฟิลด์เพิ่มเติมที่ใช้ได้ในแท็บข้างใน:
- **Operating System** — OS ที่ลง
- **Components** — CPU, RAM, HDD, Network card (กรอกเองหรือ scan ด้วย agent)
- **Software** — software ที่ติดตั้ง (ผูกกับทะเบียน software)
- **Connections** — จอ / printer ที่ต่อกับเครื่องนี้
- **Documents** — แนบไฟล์ใบส่งของ ใบประกัน รูปครุภัณฑ์
- **Tickets** — ประวัติการแจ้งซ่อม
- **History** — log การแก้ไขข้อมูล asset

## ใช้ Template ลดเวลากรอก

ถ้าต้องเพิ่ม asset หลายชิ้นที่คล้ายกัน:

1. กรอก asset ตัวแรกให้ครบ (ทั้ง field ทั่วไป + components + software)
2. ที่ asset นั้น → ปุ่ม **Actions** → **Add as a template**
3. ตั้งชื่อ template เช่น `NB-DELL-Latitude-3540`
4. ครั้งต่อไปสร้าง asset → **Add a new item from template** → เลือก template → กรอกเฉพาะ field ที่ต่างกัน (Serial, Inventory number)

## Bulk Import จาก CSV / Excel

ถ้ามีรายการ asset อยู่ใน Excel แล้ว:

1. ติดตั้ง plugin **Data Injection** ผ่าน **Setup → Marketplace**
2. เตรียม CSV (UTF-8) ที่มี header ตรงกับ field ของ GLPI
3. **Tools → Import data** → upload CSV → mapping column → import

ตัวอย่าง column ขั้นต่ำสำหรับ Computer:
```
Name,Serial,InventoryNumber,Manufacturer,Model,Location,User,State
KPH-PC-001,SN12345,55-001-001,Dell,OptiPlex 7080,อาคาร 1/ชั้น 2/ห้อง 201,somchai.k,In production
```

## Auto-discovery ด้วย GLPI Agent

ทางเลือกที่ดีกว่ากรอกมือ — ติดตั้ง **GLPI Agent** บนเครื่องลูกข่าย แล้วระบบจะ scan + อัปเดต asset อัตโนมัติ

1. ติดตั้ง plugin **GLPI Inventory** ที่ฝั่ง server (ผ่าน Marketplace)
2. ดาวน์โหลด GLPI Agent จาก <https://glpi-agent.readthedocs.io/>
   - Windows: `.msi`
   - Linux: package ใน repo distro
3. ติดตั้งบน client พร้อมระบุ server URL: `http://<server-ip>:7764`
4. รอ 1 ชม. → asset จะปรากฏใน GLPI พร้อม CPU/RAM/Disk/Software ครบ

> เหมาะกับเครื่อง 50 เครื่องขึ้นไป — ติดตั้งครั้งเดียวประหยัดเวลามาก

## Status Lifecycle ของ Asset

แนะนำใช้ status ตามวงจรชีวิต:

```
In stock (รับเข้าคลัง)
    ↓
Reserved (จองให้ผู้ใช้)
    ↓
In production (ใช้งานจริง)
    ↓ ↓
In repair  Out of order
    ↓        ↓
    └──→ Removed (ตัดจำหน่าย)
```

ตั้งใน **Setup → Dropdowns → Status of items** ให้ครอบคลุมทั้ง flow

## Reports / รายงาน

- **Tools → Reports** — มี report พื้นฐาน
- **Plugin: Reports** — เพิ่ม report สำเร็จรูป (รายงานครุภัณฑ์, รายการตามผู้ใช้, รายการตามสถานที่)
- **Plugin: More Reports** — ขยายเพิ่ม

## Best Practice

- **Naming convention** — ตั้งระบบชื่อให้สื่อเสมอ (`<หน่วยงาน>-<ประเภท>-<ลำดับ>`)
- **กรอก Location ให้ละเอียดถึงห้อง** — มีประโยชน์ตอนแจ้งซ่อม + ตรวจนับ
- **ผูก asset กับ user ทุกชิ้น** — รู้ว่าใครใช้อะไร เวลามีปัญหา จะ ping ได้ตรงคน
- **แนบ document** — ใบประกัน, ใบส่งของ, รูปสภาพ asset (ก่อน/หลังซ่อม)
- **ตรวจนับประจำปี** ใช้ field `last_inventory_update` กรองหาชิ้นที่ไม่มีคน scan นาน
