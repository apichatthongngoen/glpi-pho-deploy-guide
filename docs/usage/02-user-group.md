# การสร้าง User & Group

> **User** = ผู้ใช้รายบุคคล
> **Group** = กลุ่มผู้ใช้ (ทีม IT, ฝ่ายพัสดุ, ฯลฯ) ใช้ assign ticket ให้ทั้งกลุ่มในคราวเดียว

## ความสัมพันธ์ User – Profile – Entity

| สิ่งที่กำหนด | ความหมาย | ตัวอย่าง |
|---|---|---|
| **User** | ตัวบัญชีผู้ใช้ | `somchai.k` |
| **Profile** | บทบาท/สิทธิ์ในระบบ | Self-Service / Technician / Admin / Super-Admin |
| **Entity** | หน่วยงานที่อนุญาตให้เห็นข้อมูล | `กลุ่มงาน IT` |
| **Group** | สังกัดทีม (ใช้ assign งาน) | `ทีมช่างคอมพิวเตอร์` |

หนึ่ง user สามารถมีได้หลาย Profile + Entity (เช่น เป็น Technician ใน entity A และเป็น Self-Service ใน entity B)

## Profile มาตรฐานที่ติดมากับ GLPI

| Profile | สำหรับใคร | ทำอะไรได้ |
|---|---|---|
| **Self-Service** | ผู้ใช้ทั่วไป | เปิด ticket แจ้งปัญหา, ดูสถานะ ticket ตัวเอง |
| **Observer** | ผู้บริหาร / หัวหน้า | อ่านอย่างเดียว, ดูรายงาน |
| **Hotliner** | คอลเซ็นเตอร์ | รับเรื่อง / สร้าง ticket แทนผู้ใช้ |
| **Technician** | ช่าง IT | รับ ticket, แก้ปัญหา, อัปเดต asset |
| **Supervisor** | หัวหน้าช่าง | ทุกอย่างของ Technician + assign งาน + ดู group |
| **Admin** | ผู้ดูแลระบบ entity | จัดการ user / asset / ticket ภายใน entity |
| **Super-Admin** | ผู้ดูแลทั้งระบบ | ทุกอย่าง รวม Setup |

## สร้าง User ทีละคน

1. **Administration → Users** → กด **+**
2. กรอก:
   - **Login**: ชื่อย่อภาษาอังกฤษ (เช่น `somchai.k`) — ใช้ login เข้าระบบ
   - **Surname / First name**: ชื่อ-นามสกุล
   - **Email**: อีเมลที่ทำงาน (ใช้รับ notification)
   - **Phone / Mobile phone**: เบอร์ติดต่อ (optional)
   - **Password / Password confirmation**: ตั้งครั้งแรก ผู้ใช้เปลี่ยนเองได้ภายหลัง
   - **Active**: ✓
3. กด **+ Add**
4. เปิด user ที่เพิ่งสร้าง → ไปแท็บ **Authorizations** → กด **+**
   - **Profile**: เลือกบทบาท
   - **Entity**: เลือก entity ที่ user เห็นได้
   - **Recursive**: ✓ ถ้าต้องการให้เห็น entity ลูกด้วย

## Import User จาก LDAP / Active Directory (แนะนำถ้ามี AD)

ถ้า สสจ มี AD อยู่แล้ว ไม่ต้องสร้าง user ทีละคน:

1. **Setup → Authentication → LDAP directories** → **+**
2. กรอก:
   - **Name**: เช่น `AD-สสจ`
   - **Server**: hostname ของ DC เช่น `dc01.pho.example`
   - **Port**: `389` (LDAP) หรือ `636` (LDAPS)
   - **BaseDN**: `DC=pho,DC=example`
   - **RootDN**: bind user เช่น `CN=glpi,OU=Service Accounts,DC=pho,DC=example`
   - **Password**: รหัส bind user
   - **Login field**: `sAMAccountName`
3. กด **Test** ตรวจการเชื่อมต่อ
4. **Administration → Users** → ปุ่ม **LDAP directory link** → **Import users**
5. ตั้ง **Sync** อัตโนมัติได้ใน Setup → Automatic actions

## สร้าง Group

1. **Administration → Groups** → กด **+**
2. กรอก:
   - **Name**: เช่น `ทีมช่างคอมพิวเตอร์`
   - **As child of**: parent group (ถ้ามีโครงสร้างซ้อน)
   - **Visible in a ticket**: ✓ (ให้ assign ticket ให้ group นี้ได้)
   - **Can be requester**: ✓ (ถ้าทั้ง group สามารถเป็นผู้ขอได้)
   - **Can be assigned**: ✓ (ให้ technician รับงานจาก group นี้)
3. กด **+ Add**
4. เพิ่มสมาชิก: เปิด group → แท็บ **Used items** → **Users** → เลือก user

## ตั้ง Default View ของแต่ละ Profile

- **Setup → Profiles** → เลือก profile (เช่น Technician)
- ปรับสิทธิ์ที่ละเอียดได้ทุกเมนู (ดู / แก้ไข / สร้าง / ลบ)

> ปกติไม่ต้องแก้ — Profile default ครอบคลุม use case ส่วนใหญ่แล้ว

## Best Practice

- ตั้ง **password policy** ที่ Setup → General → Security
- เปิด **Two-factor authentication** สำหรับ admin (Setup → General)
- ใช้ LDAP/AD แทนสร้าง user มือ ถ้า สสจ มี AD อยู่แล้ว
- ตั้ง **session timeout** ให้สั้น (เช่น 30 นาที) สำหรับเครื่องสาธารณะ
