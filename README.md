# 🛠️ Bash Assignment — sig.conf Interactive Updater

A shell script that interactively updates configuration values in a `sig.conf` file based on validated user input.

---

## 📌 What This Assignment Is About

In real-world systems, configuration files store important settings for different components.  
This assignment simulates that — we have a config file (`sig.conf`) that holds settings for different ETL pipeline components, and we built a Bash script to update those settings safely and interactively.

---

## 📁 Project Structure

```
Bash_Assignment/
│
├── assignment.sh     # Main shell script (takes input & updates the file)
└── sig.conf          # Configuration file (the file that gets updated)
```

---

## 📄 Understanding sig.conf

The `sig.conf` file is the configuration file that our script modifies.  
Each line in this file follows a fixed format:

```
<view> ; <scale> ; <component> ; ETL ; vdopia-etl=<count>
```

### What each field means:

| Field | Example Value | What It Represents |
|-------|--------------|-------------------|
| view | `vdopiasample` | Which platform (Auction or Bid) |
| scale | `MID` | Load scale of the component |
| component | `INGESTOR` | Name of the ETL component |
| ETL | `ETL` | Fixed label — never changes |
| count | `vdopia-etl=3` | Number of instances running |

### View Name Mapping:

| User Types | Stored in File As |
|-----------|-------------------|
| `Auction` | `vdopiasample` |
| `Bid` | `vdopiasample-bid` |

### Sample sig.conf:

```
vdopiasample ; MID ; INGESTOR ; ETL ; vdopia-etl=3
vdopiasample ; LOW ; JOINER ; ETL ; vdopia-etl=5
vdopiasample ; HIGH ; WRANGLER ; ETL ; vdopia-etl=2
vdopiasample ; MID ; VALIDATOR ; ETL ; vdopia-etl=7
vdopiasample-bid ; HIGH ; INGESTOR ; ETL ; vdopia-etl=4
vdopiasample-bid ; LOW ; JOINER ; ETL ; vdopia-etl=6
vdopiasample-bid ; MID ; WRANGLER ; ETL ; vdopia-etl=1
vdopiasample-bid ; HIGH ; VALIDATOR ; ETL ; vdopia-etl=9
```

---

## ⚙️ How the Script Works

The script asks the user for **4 inputs**, validates each one, finds the matching line in `sig.conf`, and updates **only that one line**.

### The 4 Inputs:

| # | Input | Valid Options |
|---|-------|--------------|
| 1 | Component Name | `INGESTOR` / `JOINER` / `WRANGLER` / `VALIDATOR` |
| 2 | Scale | `MID` / `HIGH` / `LOW` |
| 3 | View | `Auction` / `Bid` |
| 4 | Count | Any single digit `0–9` |

### Step-by-Step Flow:

```
Step 1 → Check if sig.conf exists (if not, show error and exit)
Step 2 → Ask user for Component → Validate it
Step 3 → Ask user for Scale → Validate it
Step 4 → Ask user for View → Validate it (map to internal name)
Step 5 → Ask user for Count → Validate it (must be single digit)
Step 6 → Show summary of all inputs
Step 7 → Ask for confirmation (y/n)
Step 8 → Find the matching line using View + Component
Step 9 → Update Scale and Count in that line only
Step 10 → Save the file and display the updated content
```

---

## 🔍 Key Logic Explained

### 1. Input Validation (while loop)
Every input uses a `while true` loop — the script keeps asking until the user gives a valid value.

```bash
while true; do
    read -rp "Enter Component: " COMPONENT
    COMPONENT="${COMPONENT^^}"   # auto-converts to UPPERCASE
    # check if it's in valid list...
    # if valid → break out of loop
    # if invalid → show error, ask again
done
```

### 2. Finding the Right Line (awk)
The script uses `awk` to find and update exactly one line.  
It matches the line using two identifiers — **View** and **Component** together.

```
Line:   vdopiasample ; MID ; INGESTOR ; ETL ; vdopia-etl=3
Field:       $1        $2       $3      $4        $5

Match when: $1 == "vdopiasample" AND $3 == "INGESTOR"
Then:       $2 = new scale
            digit in $5 = new count
```

### 3. Safe File Update (temp file)
The script writes the updated content to a **temporary file first**, then replaces the original.  
This prevents data loss if something goes wrong mid-write.

```bash
awk '...' sig.conf > temp_file   # write to temp
mv temp_file sig.conf            # replace original safely
```

---

## 🚀 How to Run

### Prerequisites
- Linux / macOS terminal
- Bash shell
- `awk` (pre-installed on all Unix systems)

### Steps

**1. Clone the repository:**
```bash
git clone https://github.com/<your-username>/Bash_Assignment.git
cd Bash_Assignment
```

**2. Give execute permission to the script:**
```bash
chmod +x assignment.sh
```

**3. Run the script:**
```bash
bash assignment.sh
```

---

## 💻 Example Run

```
=================================================
       sig.conf Interactive Updater Tool
=================================================

[1] Component Name
    Valid options: INGESTOR / JOINER / WRANGLER / VALIDATOR
    Enter Component: INGESTOR
    ✔ Component accepted: INGESTOR

[2] Scale
    Valid options: MID / HIGH / LOW
    Enter Scale: HIGH
    ✔ Scale accepted: HIGH

[3] View
    Valid options: Auction / Bid
    Enter View: Auction
    ✔ View accepted: Auction → 'vdopiasample'

[4] Count
    Valid options: A single digit number (0-9)
    Enter Count: 8
    ✔ Count accepted: 8

--- Input Summary ---
  Component : INGESTOR
  Scale     : HIGH
  View      : Auction (vdopiasample)
  Count     : 8

Proceed with update? (y/n): y

--- Updated Line Preview ---
  vdopiasample ; HIGH ; INGESTOR ; ETL ; vdopia-etl=8

✔ sig.conf updated successfully!
```

**Before update:**
```
vdopiasample ; MID ; INGESTOR ; ETL ; vdopia-etl=3   ← this line
```

**After update:**
```
vdopiasample ; HIGH ; INGESTOR ; ETL ; vdopia-etl=8  ← only this changed
```

---

## ✅ Validation Rules

| Input | Rule | Example — Valid | Example — Invalid |
|-------|------|----------------|-------------------|
| Component | Must be one of 4 options | `INGESTOR` | `INGESTER` |
| Scale | Must be one of 3 options | `HIGH` | `MEDIUM` |
| View | Must be Auction or Bid | `Bid` | `BID` (auto-fixed) |
| Count | Exactly one digit (0-9) | `7` | `12` or `ab` |

> 💡 Component, Scale inputs are **case-insensitive** — `ingestor`, `INGESTOR`, `Ingestor` all work!

---

## 🧠 Concepts Used

| Concept | Used For |
|---------|---------|
| `while true` loop | Keep asking until valid input |
| `${VAR^^}` | Convert input to uppercase automatically |
| `=~ ^[0-9]$` | Regex to validate single digit |
| `awk -F' ; '` | Split line into fields by ` ; ` separator |
| `sub()` in awk | Replace count value inside a field |
| `mktemp` | Create safe temporary file |
| `mv` | Atomic file replace after update |

---

## 👨‍💻 Author

**Kunal Pal**  