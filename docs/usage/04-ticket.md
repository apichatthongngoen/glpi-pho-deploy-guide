# Ticket / Helpdesk — ระบบรับแจ้งและติดตามงาน

> หัวใจของ GLPI — รับเรื่อง, มอบหมาย, ติดตาม, สรุป — ครบในที่เดียว

## Workflow มาตรฐาน

```
New (เปิดใหม่)
    ↓
Processing — Assigned (มอบหมายให้คน)
    ↓
Processing — Planned (นัดหมาย)
    ↓
Pending (รอผู้แจ้ง / รออะไหล่)
    ↓
Solved (แก้แล้ว — รอผู้แจ้งยืนยัน)
    ↓
Closed (ปิด)
```

## ผู้เกี่ยวข้องใน Ticket

| Role | ใคร | ทำอะไร |
|---|---|---|
| **Requester** | ผู้แจ้ง | สร้าง ticket, ตอบกลับ, ยืนยันปิด |
| **Watcher** | ผู้ติดตาม | อ่าน ticket แต่ไม่แก้ |
| **Assigned to (technician)** | ช่างที่รับงาน | แก้ปัญหา, อัปเดต, ปิด |
| **Assigned to (group)** | ทีมที่รับงาน | สมาชิกในทีมหยิบไปทำได้ |
| **Assigned to (supplier)** | ร้านค้าภายนอก | ส่งซ่อมร้าน, ติดตาม |

## ตั้งค่าก่อนเปิดใช้งานจริง

ก่อนให้ผู้ใช้แจ้งเรื่องเข้ามา ต้องเตรียม:

### 1. ITIL Categories (หมวดเรื่อง)

**Setup → Dropdowns → ITIL Categories** — สร้างหมวดหมู่หลัก:

ตัวอย่างของ สสจ:
```
Hardware
├── Computer (เครื่องช้า, บูทไม่ขึ้น, ...)
├── Printer (พิมพ์ไม่ออก, กระดาษติด, หมึกหมด)
├── Monitor / Screen
└── Network device

Software
├── Operating System
├── Microsoft Office
├── HOSxP / e-Claim / ระบบงาน
└── Antivirus

Network
├── Internet ช้า / หลุด
├── ขอเข้าใช้ Wi-Fi
└── ขอเปิด port / VPN

Account
├── ขอ user ใหม่
├── ลืมรหัส
└── ขอสิทธิ์เข้าระบบ

Service Request
├── ติดตั้งเครื่องใหม่
├── ย้ายเครื่อง
└── ขอข้อมูล / รายงาน
```

### 2. Locations (สถานที่)

**Setup → Dropdowns → Locations** — สร้างผังสถานที่ลำดับชั้น:

```
สำนักงาน สสจ.
├── อาคาร 1
│   ├── ชั้น 1
│   │   ├── ห้องประชุม
│   │   └── ห้อง IT
│   └── ชั้น 2
│       ├── ห้อง 201
│       └── ห้อง 202
└── อาคาร 2
```

### 3. Priority / Urgency Matrix

**Setup → General → Assistance** — ปรับ matrix ระหว่าง Urgency × Impact ให้ออกมาเป็น Priority อัตโนมัติ

ค่า default ใช้ได้ดีอยู่แล้ว — ปรับเฉพาะถ้าต้องการ

### 4. SLA (Service Level Agreement) — optional

ถ้าต้องการกำหนดเวลาการตอบ/แก้:

1. **Setup → SLA** → กด **+**
2. ตั้ง:
   - **Name**: เช่น `SLA-Hardware-Standard`
   - **Type**: Time to own (เวลารับเรื่อง) / Time to resolve (เวลาแก้)
   - **Calendar**: เลือกปฏิทินทำงาน (เช่น จ-ศ 8:30-16:30 เว้นวันหยุดราชการ)
   - **Maximum time**: เช่น 4 ชม. / 8 ชม. / 1 วัน / 3 วัน
3. ผูก SLA กับ ITIL Category หรือ priority

### 5. Ticket Templates

ใช้ทำให้ผู้แจ้ง / เจ้าหน้าที่กรอกข้อมูลได้ครบถ้วน:

**Setup → Dropdowns → Templates → Ticket templates** → สร้าง template ที่บังคับฟิลด์สำคัญ (เช่น Location, Asset)

## ขั้นตอนการรับแจ้ง

### A) ผู้ใช้แจ้งเองผ่าน Self-Service

1. ผู้ใช้เปิด `http://<server-ip>:7764` → login (หรือ SSO ผ่าน LDAP)
2. หน้า home แสดงปุ่ม **Create a ticket**
3. กรอก:
   - **Type**: Incident (เกิดปัญหา) / Request (ขอบริการ)
   - **Category**: เลือกหมวด
   - **Title**: หัวข้อสั้น ๆ
   - **Description**: รายละเอียด
   - **Location**: ที่ตั้ง
   - แนบไฟล์/รูปได้
4. กด **Submit**

### B) เจ้าหน้าที่ IT สร้าง ticket แทนผู้แจ้ง

(สำหรับเคสรับโทรศัพท์ / รับแจ้งผ่าน Line)

1. **Assistance → Tickets** → กด **+**
2. กรอก field เดียวกัน + เพิ่ม **Requester** เป็นผู้แจ้งจริง
3. กด **+ Add**

## ขั้นตอนการแก้ไข (Technician)

1. **Assistance → Tickets** — เห็น list ticket ที่ assign ให้ตน / ทีม
2. คลิกเปิด ticket → แท็บ **Processing**
3. ระหว่างทาง:
   - **Followup** — บันทึกความคืบหน้า, ตอบผู้แจ้ง
   - **Task** — สร้าง subtask, นัดหมาย, ลง time spent
   - **Document** — แนบรูป/ไฟล์
   - **Status → Pending** — ถ้าต้องรอผู้แจ้ง / รออะไหล่
4. แก้เสร็จ → กด **Add a solution**:
   - **Solution type**: เลือกหมวด solution
   - **Description**: อธิบายว่าแก้อย่างไร
   - บันทึก
5. Status เปลี่ยนเป็น **Solved** → ระบบรอผู้แจ้งยืนยัน
6. ผู้แจ้งกด **Approve** → ticket ปิด
   หรือถ้าเงียบเกินเวลา default (ตั้งใน Setup) ระบบปิดให้อัตโนมัติ

## ตัวอย่าง Use Case

### Case 1: Printer พิมพ์ไม่ออก

> ผู้ใช้แจ้ง "พิมพ์งานไม่ออกที่ห้อง 201"
> 1. **เจ้าหน้าที่รับเรื่อง**: เปิด ticket แทนผู้แจ้ง → category = `Hardware/Printer`, location = `อาคาร 1/ชั้น 2/ห้อง 201`
> 2. **Assign**: ทีม `ทีมช่างคอมพิวเตอร์` → priority = Medium
> 3. **Technician** หยิบงาน → status = Assigned
> 4. ลงพื้นที่ → ผ้าหมึกหมด → เปลี่ยนผ้าหมึก
> 5. **Solution**: "เปลี่ยนผ้าหมึกตลับ HP CF217A"
> 6. ผูก ticket นี้กับ asset `KPH-PRT-005` → ประวัติการซ่อมจะอยู่ที่ asset
> 7. Status → Solved → ผู้แจ้งยืนยัน → Closed

### Case 2: ขอติดตั้งเครื่องใหม่

> หน่วยงานกลุ่มงาน A ขอติดตั้งเครื่อง notebook ใหม่ 1 เครื่อง
> 1. ผู้แจ้งเปิด ticket → type = `Request`, category = `Service Request/ติดตั้งเครื่องใหม่`
> 2. หัวหน้าทีม IT รับ → สร้าง **Task** ย่อย:
>    - Task 1: เบิก notebook จากคลัง
>    - Task 2: ลง OS + software มาตรฐาน
>    - Task 3: ส่งมอบเครื่อง + บันทึก asset
> 3. Technician เคลียร์ทีละ task → ปิด task แต่ละอัน
> 4. ครบทุก task → ปิด ticket

## Mass Action

Ticket หลายอันในหน้า list ติ๊ก ✓ → กดปุ่ม **Actions**:
- **Assign** ให้คน/group เดียวกันพร้อมกัน
- **Change status**
- **Add followup**
- **Close**

## Saved Searches

ค้นหา ticket ตามเงื่อนไขที่ใช้บ่อย → กด **Save** → เก็บไว้ใช้ครั้งต่อไป
หรือ pin เป็น **Bookmark** เพื่อขึ้นเมนูซ้าย

## Statistics & KPI

**Assistance → Statistics** มีกราฟพร้อม:
- จำนวน ticket ตามวัน/เดือน/ปี
- เวลาเฉลี่ยในการรับ / แก้
- จำนวนตาม technician / category / entity

ใช้ทำรายงานประจำเดือน/ไตรมาส

## Best Practice

- **กรอก Solution ทุกครั้ง** — ไม่ใช่แค่ปิด เพราะ solution กลายเป็น knowledge base ที่ search ได้ครั้งหน้า
- **ผูก ticket กับ asset เสมอ** — ติดตามประวัติการซ่อมของชิ้นนั้นได้
- **ใช้ Followup สื่อสารผู้แจ้ง ไม่ใช่ Task** (Task เป็นโน้ตภายในทีม IT)
- **Tag Priority ให้ตรงความเร่งด่วนจริง** — ไม่งั้น dashboard SLA จะเพี้ยน
- **ปิด ticket ที่เก่ากว่า 90 วันโดยไม่มี activity** — ให้ระบบ auto-close ผ่าน Setup → Automatic actions
