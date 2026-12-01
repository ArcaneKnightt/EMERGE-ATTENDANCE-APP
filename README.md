# CNEST Attendance (Emerge) – KLE Technological University

A complete, offline-first Android attendance application built with Flutter for the **CNEST** team at **KLE Technological University**.

It loads all **52 CNEST members** across the 6 teams (`LEADS`, `DESIGN`, `MEDIA`, `TECH`, `CONTENT`, `HR`) from the bundled `CNEST 26 (1).xlsx` workbook, scans college ID card 1D barcodes (containing member SRNs), supports manual SRN lookup, tracks real-time team-wise statistics, persists sessions locally in SQLite, and exports CSV reports.

---

## 1. Where Your Data Is Stored

### A. Initial Member Roster (Excel Workbook)
- **File Location in Project**: `assets/data/CNEST 26 (1).xlsx` (copied from the root `CNEST 26 (1).xlsx`).
- **How It Works**: The Excel file is bundled directly inside the APK so the app works **100% offline** with zero internet connection required.
- **First Launch Import**: When you open the app, `ExcelImportService` (`lib/services/excel_import_service.dart`) reads all 6 sheets (`LEADS`, `DESIGN`, `MEDIA`, `TECH`, `CONTENT`, `HR`), normalizes all 52 SRNs to uppercase, removes extra spaces, and saves them into the phone's local SQLite database.

### B. Attendance & Session Storage (Local SQLite Database on Phone)
- **Database Engine**: SQLite via the `sqflite` package (`lib/database/database_helper.dart`).
- **On-Device File Path**:
  ```text
  /data/data/in.ac.kletech.cnest.cnest_attendance/databases/cnest_attendance.db
  ```
- **Tables Stored**:
  1. `members`: Stores `srn` (Primary Key), `name`, `team`, `semester`, `branch`, and `designation`.
  2. `sessions`: Stores each meeting/event session (`id`, `title`, `created_at`, `is_active`).
  3. `attendance`: Stores every member's attendance per session (`session_id`, `srn`, `status` [`PRESENT`/`ABSENT`], `timestamp`, and `method` [`BARCODE`/`MANUAL`]).
- **Persistence Guarantee**: Closing the app, switching apps, or restarting your phone **never** erases your attendance. Everything is written immediately to `cnest_attendance.db`.

### C. Exported CSV Files
- When you export attendance, `ExportService` (`lib/services/export_service.dart`) generates a `.csv` file in the app's temporary cache directory:
  ```text
  CNEST_Attendance_<Session_Title>_<Filter>.csv
  ```
- It immediately opens the **Android Native Share Sheet**, allowing you to save the file to **Downloads / Google Drive**, or send it directly via **WhatsApp, Gmail, or Telegram**.

---

## 2. How to Reset Attendance to 0 Before an Event

Before your event or meeting starts (especially after testing the scanner), you have **two ways** to start with `Present: 0` and `Absent: 52`:

### Option 1: Reset the Current Session to 0 (Clears Test Scans)
Use this if you were testing the app before the event and want to wipe the current session back to `0`:
1. Open the app to the **Home** tab.
2. In the top-right app bar, tap the **Reset icon** (`↺` / `Reset Current Session to 0`).
3. A confirmation dialog will appear: **"Reset Attendance to 0?"**
4. Tap **Reset to 0**.
5. All 52 members in the current session are immediately reset to **ABSENT**, and the dashboard will show:
   - **Total Members**: `52`
   - **Present**: `0`
   - **Absent**: `52`
   - **Overall Attendance**: `0.0%`

### Option 2: Start a New Named Session (Keeps Previous Event History)
Use this if you want to keep a previous meeting's attendance saved in **History** while starting fresh (`0` present) for a new event:
1. On the **Home** tab (top-right `+` icon) or on the **History** tab (top-right **+ New Session** button), tap to create a new session.
2. Enter the event or meeting name (e.g., `Emerge Orientation - 13 Nov`).
3. Tap **Create Session** / **Start Session**.
4. The new session becomes active with **Present: 0** and **Absent: 52**, while your previous session remains safely stored in the **History** tab.

---

## 3. How to Mark Attendance During the Event

### Method A: Barcode Scanning (Primary)
1. Tap **Scan Attendance** on the Home card or tap the **Scan** button in the bottom navigation bar.
2. Point the camera at the member's KLE Tech college ID barcode.
3. As soon as the barcode (SRN) is detected:
   - The phone vibrates (haptic feedback) and marks the member **PRESENT** immediately.
   - A green confirmation banner appears at the bottom showing **Name, SRN, Team, Branch, and Semester**.
   - The scanner stays open and ready for the next person—no extra button presses required.
   - If the same ID card is scanned again, an amber **"Already Marked Present"** banner is shown (it will **never** accidentally mark them absent).

### Method B: Manual SRN Entry (Fallback if ID Card Is Damaged/Unavailable)
1. Tap **Manual Entry** on the Home screen (or tap **Manual** in the top-right of the Scanner screen).
2. Type the full or partial SRN (e.g., `02FE23BCS136` or just `BCS136` or `02FE25`) — search is **case-insensitive**.
3. Tap **Mark Present** next to the matching member.

### Method C: Toggle Present / Absent from Member Directory
1. Go to the **Members** tab in the bottom navigation bar.
2. Search by name/SRN or filter by Team (`LEADS`, `DESIGN`, `MEDIA`, `TECH`, `CONTENT`, `HR`) or Status (`All`, `Present`, `Absent`).
3. Tap the **PRESENT / ABSENT badge** on any member card (or open their profile and tap **Mark Present** / **Mark Absent**) to change their status manually.

---

## 4. How to Export Attendance After the Event

Once the event is over, you can export the attendance as a clean `.csv` spreadsheet:

1. Tap **Export CSV** on the **Home** dashboard card (or tap the Share icon in the top-right app bar, or tap **Export CSV** on any past session in the **History** tab).
2. Choose what you want to export:
   - **Complete Attendance**: All 52 members with their `PRESENT`/`ABSENT` status, timestamp, and marking method (`BARCODE` / `MANUAL`).
   - **Only Present Members**: Filtered list of only those who attended.
   - **Only Absent Members**: Filtered list of absentees.
   - **Team-wise Attendance**: Select a specific cluster (`LEADS`, `DESIGN`, `MEDIA`, `TECH`, `CONTENT`, `HR`) to export only that team.
3. Tap **Export & Share CSV**.
4. Select **Save to Device / Drive**, **WhatsApp**, **Gmail**, or any app from the Android share sheet.

### Exported CSV Columns
| Column | Description |
| :--- | :--- |
| `SL. NO` | Serial number (`1` to `N`) |
| `NAME` | Member full name |
| `SRN` | Normalized KLE Tech SRN (e.g., `02FE23BCS136`) |
| `TEAM` | Cluster/Team (`LEADS`, `DESIGN`, `MEDIA`, `TECH`, `CONTENT`, `HR`) |
| `BRANCH` | Department (`CSE`, `ECE`, `CSE-AI`, `EEE`, `Mechanical`, `Biomedical`, `Civil`, `Chemical`) |
| `SEMESTER` | Semester (`1st Sem`, `3rd Sem`, `5th Sem`, `7th Sem`) |
| `ATTENDANCE STATUS` | `PRESENT` or `ABSENT` |
| `ATTENDANCE TIME` | Exact date & time when marked present (or `-` if absent) |
| `MARKING METHOD` | `BARCODE`, `MANUAL`, or `-` |

---

## 5. Step-by-Step Commands (Build, Run & Install Yourself)

Open PowerShell or Command Prompt inside the project folder (`c:\Users\SushilSC\Desktop\Emerge`):

### Step 1: Install Dependencies
```powershell
flutter pub get
```

### Step 2: Verify Code & Run Automated Tests
```powershell
flutter analyze
flutter test
```

### Step 3: Build the Android APK
- **Debug APK**:
  ```powershell
  flutter build apk --debug
  ```
  Output location:
  `build\app\outputs\flutter-apk\app-debug.apk`

- **Release APK** (smaller size, optimized for event day):
  ```powershell
  flutter build apk --release
  ```
  Output location:
  `build\app\outputs\flutter-apk\app-release.apk`

### Step 4: Install on Your Android Phone
- **Option A — Using USB Cable (ADB)**:
  Connect your phone with USB Debugging enabled and run:
  ```powershell
  flutter install
  ```
- **Option B — Direct APK Copy**:
  Copy `build\app\outputs\flutter-apk\app-debug.apk` (or `app-release.apk`) to your phone via USB cable, WhatsApp, or Google Drive and tap it to install.

### Updating the Member Excel File in the Future
If you ever add new members to `CNEST 26 (1).xlsx`:
1. Replace `assets/data/CNEST 26 (1).xlsx` with the updated Excel file.
2. Run `flutter build apk --debug` (or `--release`) and reinstall the APK.
