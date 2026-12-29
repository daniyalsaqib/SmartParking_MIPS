<div align="center">

# 🅿️ 8-Slot Smart Parking Simulator
### *A Beginner-Friendly MIPS Assembly Project — One Byte, Eight Slots*

![Language](https://img.shields.io/badge/Language-MIPS_Assembly-0F2942?style=for-the-badge&logo=microchip&logoColor=white)
![Simulator](https://img.shields.io/badge/Simulator-MARS_4.5-008080?style=for-the-badge&logo=openjdk&logoColor=white)
![Memory](https://img.shields.io/badge/State_Size-1_Byte_(8_Bits)-D97706?style=for-the-badge)
![Tests](https://img.shields.io/badge/Tests_Passed-12_%2F_12-16A34A?style=for-the-badge)
![Crash_Proof](https://img.shields.io/badge/Input_Parser-Crash_Proof-7C3AED?style=for-the-badge)

**Course:** CS2032 — Computer Organization & Assembly Language (Fall 2026)  
**Theme:** Theme 8 (Own Idea) · **Architecture:** 32-bit MIPS (Little-Endian)

---

</div>

## ✨ What Is This Project?

Imagine you are building a parking lot tracker in **MIPS Assembly**.  
Most beginners use **8 separate variables** (32 bytes of memory) to track 8 parking spaces.

This project does it the **real systems-engineering way**: it packs **all 8 parking slots into a single byte (`0x10010000`)**.
- **`0`** = 🟢 Free slot  
- **`1`** = 🔴 Occupied slot  

Every time you park a car, remove a car, or check the lot status, the program uses **bitwise math** (`sllv`, `and`, `or`, `nor`) to change **only one bit** without touching the other seven.

> **Why is this repo great for learning Assembly?**  
> It is completely **crash-proof** (typing `abc`, `3a`, or pressing Enter on a blank line will never crash MARS), uses **clean calling conventions** (`$a`/`$v`/`$s`/`$t`/`$sp`), and includes a live **visual bit strip** so you can watch memory change in real time.

---

## 🧠 How One Byte Holds 8 Slots (The Visual Way)

A byte has **8 bits** (numbered `7` down to `0`). We map them directly to parking slots:

```text
Memory Address: 0x10010000   (Example State: 0x24 = 36 decimal = Slots 3 & 6 Occupied)

  Slot:    [ 8 ]   [ 7 ]   [ 6 ]   [ 5 ]   [ 4 ]   [ 3 ]   [ 2 ]   [ 1 ]
  Bit:     bit 7   bit 6   bit 5   bit 4   bit 3   bit 2   bit 1   bit 0
          +-----+ +-----+ +-----+ +-----+ +-----+ +-----+ +-----+ +-----+
  Value:  |  0  | |  0  | |  1  | |  0  | |  0  | |  1  | |  0  | |  0  |
          +-----+ +-----+ +-----+ +-----+ +-----+ +-----+ +-----+ +-----+
  Weight:   128     64      32      16       8       4       2       1
  Hex:     0x80    0x40    0x20    0x10    0x08    0x04    0x02    0x01
  (MSB)                                                             (LSB)
```

### The Magic Formula
For any slot number $n$ from `1` to `8`:
$$\text{bit\_index} = n - 1 \qquad \text{and} \qquad \text{mask} = 1 \ll (n - 1)$$

| Action | Plain-English Idea | MIPS Instruction(s) | Effect on `parking_byte` |
| :--- | :--- | :--- | :--- |
| 🔍 **Check Slot** | "Is this bit already `1`?" | `and $t2, $t1, $s1` | Reads 1 bit without changing memory |
| 🚗 **Park Car** | "Turn this bit `ON` (`1`)" | `or  $t1, $t1, $s1` | Sets target bit, keeps other 7 untouched |
| 🚪 **Remove Car** | "Flip mask & turn this bit `OFF` (`0`)" | `nor $t3, $s1, $zero`<br>`and $t1, $t1, $t3` | Clears target bit, keeps other 7 untouched |
| 🧹 **Reset Lot** | "Empty all 8 slots instantly" | `sb  $zero, 0($t0)` | Writes `0x00` in one single instruction |

---

## 🎮 Live State Progression Demo

| Step | Menu Action | Binary (`8→1`) | Hex | Unsigned Dec | What Happened? |
| :---: | :--- | :---: | :---: | :---: | :--- |
| 1 | Start / Reset (`4`) | `00000000` | `0x00` | `0` | All 8 slots are empty |
| 2 | Park (`1` → `3`) | `00000100` | `0x04` | `4` | Bit 2 turned ON ($2^2 = 4$) |
| 3 | Park (`1` → `6`) | `00100100` | `0x24` | `36` | Bit 5 turned ON ($4 + 32 = 36$) |
| 4 | Duplicate (`1` → `3`) | `00100100` | `0x24` | `36` | Rejected `[OCCUPIED]`; byte unchanged |
| 5 | Remove (`2` → `3`) | `00100000` | `0x20` | `32` | Bit 2 turned OFF; Slot 6 stays occupied |
| 6 | Bounds (`1` → `9`) | `00100000` | `0x20` | `32` | Rejected `[ERROR]`; byte unchanged |
| 7 | Reset + Park (`1` → `8`) | `10000000` | `0x80` | **`128`** | **Unsigned `lbu` check!** (Never `-128`) |
| 8 | Park All (`1`–`8`) | `11111111` | `0xFF` | `255` | Full parking lot (`8 / 8` occupied) |

---

## ⚡ Quick Start (Run in 60 Seconds)

### Option A — PowerShell (Zero Setup / Auto-Download)
Open **PowerShell** on Windows and paste:

```powershell
# 1. Download & extract this repo to your Desktop
$dest = Join-Path ([Environment]::GetFolderPath("Desktop")) "SmartParking_MIPS"
$zip  = Join-Path $env:TEMP "SmartParking_MIPS.zip"
$tmp  = Join-Path $env:TEMP "SmartParking_MIPS_extract"
Invoke-WebRequest -Uri "https://github.com/daniyalsaqib/SmartParking_MIPS/archive/refs/heads/main.zip" -OutFile $zip
Expand-Archive -Path $zip -DestinationPath $tmp -Force
New-Item -ItemType Directory -Path $dest -Force | Out-Null
Copy-Item -Path (Join-Path (Get-ChildItem $tmp -Directory | Select-Object -First 1).FullName "*") -Destination $dest -Recurse -Force
Remove-Item $zip, $tmp -Recurse -Force

# 2. Install Java JRE if you don't have it yet
if (-not (Get-Command javaw, java -ErrorAction SilentlyContinue)) {
    winget install --id EclipseAdoptium.Temurin.21.JRE -e --accept-source-agreements --accept-package-agreements
}

# 3. Launch MARS 4.5 GUI and copy the .asm path to your clipboard
Set-Clipboard -Value (Join-Path $dest "src\parking_simulator.asm")
Start-Process -FilePath (Get-Command javaw, java | Select-Object -First 1).Source -ArgumentList "-jar `"$(Join-Path $dest 'Mars4_5.jar')`""
```

### Option B — Classic GUI
1. Click the green **`<> Code`** button above → **Download ZIP** → Extract it.
2. Make sure **Java (JRE/JDK)** is installed.
3. Double-click **`Mars4_5.jar`** (do not pass `.asm` as a CLI argument if you want the GUI).
4. Inside MARS: Press **`Ctrl + O`** → open `src/parking_simulator.asm`.
5. Press **`F3`** (Assemble — 0 errors) → **`F5`** (Run!).

---

## 🧩 3 MIPS Tricks Beginners Love in This Code

<details>
<summary><b>1. Why <code>lbu</code> instead of <code>lb</code>? (The <code>-128</code> Trap)</b></summary>

When Slot 8 is occupied, `parking_byte` is `10000000` (`0x80`).  
- **`lb` (load byte signed)** copies bit 7 into the upper 24 bits → `0xFFFFFF80` = **`-128`** ❌  
- **`lbu` (load byte unsigned)** fills the upper 24 bits with zeros → `0x00000080` = **`128`** ✅
</details>

<details>
<summary><b>2. Why <code>.align 2</code> right after <code>parking_byte</code>?</b></summary>

In MARS's Data Segment hex view, memory is shown in 4-byte words. Adding `.align 2` inserts 3 zero-padding bytes after `parking_byte` so `0x10010000` displays cleanly as `0x000000XX` instead of mixing adjacent ASCII characters into the same word.
</details>

<details>
<summary><b>3. Why <code>syscall 8</code> + <code>read_int_safe</code> instead of <code>syscall 5</code>?</b></summary>

MARS's built-in `syscall 5` (`read_int`) crashes with a fatal runtime error if a user types `abc`, `3a`, or presses Enter on a blank line. Instead, we read text via `syscall 8` into a 64-byte buffer, trim spaces/tabs, check every ASCII digit (`48`–`57`), guard against overflow (`> 100000000`), and convert cleanly using shifts (`8x + 2x = 10x`).
</details>

---

## 🗂️ Repository Structure

```text
SmartParking_MIPS/
├── README.md                                  ← You are here!
├── Mars4_5.jar                                ← MIPS Assembler & Runtime Simulator (4.5)
├── src/
│   └── parking_simulator.asm                  ← Full 690-line ASCII MIPS source (SHA-256 verified)
├── docs/
│   ├── COAL Fall 26 - Project Kit.pdf         ← CS2032 Fall 26 project kit
│   ├── Form A_ Project Proposal.docx          ← Initial project proposal
│   ├── Form_B_Checkpoint_Report.docx          ← Project checkpoint report
│   ├── Form_C_Design_Note.docx                ← 2-page technical design note & trade-offs
│   ├── Form_D_Contribution_Statement.docx     ← Group contribution breakdown
│   ├── SmartParking_MIPS_Handover_Manual.pdf  ← Handover manual
│   ├── full_test_log.txt                      ← 12 / 12 automated headless test suite output
│   └── test_run_output.txt                    ← Verification run log
└── screenshots/                               ← 12 live MARS 4.5 GUI captures (0x00 → 0xFF)
```

---

## ✅ Verified Checksum & Test Suite

- **Source File:** `src/parking_simulator.asm` (`690` lines, ASCII, no BOM)  
- **SHA-256:** `CC255F43F5B356EF26C4977B51FE13163AF51492558ECE4AB750490BBC51D42B`  
- **Test Score:** **12 / 12 Passed** (`docs/full_test_log.txt`) — covers Form A Tests 1–4, empty removes, bounds checks (`-1`, `0`, `9`), garbage inputs (`abc`, `3a`, `3 6`, blank), Slot 8 unsigned MSB (`128`), full lot (`0xFF`), reset (`0x00`), and clean `syscall 10` exit.

---

<div align="center">

### 👥 Project Team (CS2032 COAL — Fall 2026)

| Member | Module | Core Procedures |
| :--- | :--- | :--- |
| **Noor Mustafa** (`f2025376314`) | Menu, Safe Input & Validation | `main`, `menu_loop`, `read_int_safe`, `validate_slot` |
| **Umamah Khalil** (`f2025376349`) | Bit-Mask, Park, Remove & Reset | `compute_mask`, `park_car`, `remove_car`, `reset_lot` |
| **Faiqa Jabbar** (`f2025376350`) | Status Display & Memory Printers | `view_status`, `print_byte_info`, `print_bin/hex_*` |

*Built for learning 32-bit MIPS Assembly the clean, crash-proof way.*

</div>