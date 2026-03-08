# ACAS on macOS - Complete Setup Guide

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [Installation Steps](#installation-steps)
3. [Running ACAS](#running-acas)
4. [First-Time Setup](#first-time-setup)
5. [Troubleshooting](#troubleshooting)
6. [System Navigation](#system-navigation)

---

## Prerequisites

### Required Software
- **macOS** (any recent version)
- **GnuCOBOL 3.2.0** or later
- **Terminal** app (80x24 minimum size)

### Install GnuCOBOL on macOS

```bash
# Using Homebrew (recommended)
brew install gnucobol

# Verify installation
cobc --version
# Should show: GnuCOBOL 3.2.0 or later
```

---

## Installation Steps

### Step 1: Navigate to ACAS Directory

```bash
cd /Users/maxiarmesto/Desktop/applewood/applewood_demo/0_legacy_app
```

### Step 2: Compile the System

```bash
# Compile all modules (without database support)
./comp-all-no-rdbms.sh
```

**What this does:**
- Sets up COBOL copybook paths
- Compiles all subsystems: common, general, irs, purchase, sales, stock
- Creates executable modules and shared libraries (.so files)
- Takes a few minutes to complete

### Step 3: Install ACAS

```bash
# Run installation script
./install-ACAS.sh
```

**What this does:**
- Creates `~/bin` directory for executables
- Moves compiled programs to `~/bin`
- Creates `~/ACAS` directory for data files
- Creates subdirectories: `~/ACAS/archives` and `~/ACAS/temp-backups`
- Adds environment variables to `~/.bashrc`

### Step 4: Configure Environment

```bash
# Close and reopen your terminal
# OR source the bashrc file:
source ~/.bashrc
```

### Step 5: Verify Installation

```bash
# Check that all necessary files exist
ls -la ~/bin/ACAS
ls -la ~/bin/irs ~/bin/sales ~/bin/purchase ~/bin/stock ~/bin/general
ls -la ~/ACAS
```

---

## Running ACAS

### Option 1: Using the Wrapper Script (Recommended)

Create a wrapper script for easy execution:

```bash
# Create wrapper script
cat > ~/bin/acas-run.sh << 'EOF'
#!/bin/bash
export ACAS_LEDGERS="$HOME/ACAS"
export ACAS_BIN="$HOME/bin"
export COB_LIBRARY_PATH="$HOME/bin"
export COB_SCREEN_ESC=YES
export COB_SCREEN_EXCEPTIONS=YES

cd $ACAS_LEDGERS
$ACAS_BIN/ACAS
EOF

# Make it executable
chmod +x ~/bin/acas-run.sh

# Run ACAS
~/bin/acas-run.sh
```

### Option 2: Running with Manual Environment Variables

```bash
ACAS_LEDGERS="$HOME/ACAS" \
ACAS_BIN="$HOME/bin" \
COB_LIBRARY_PATH="$HOME/bin" \
COB_SCREEN_ESC=YES \
COB_SCREEN_EXCEPTIONS=YES \
~/bin/ACAS
```

### Available Modules

You can run specific modules independently:

| Command | Module | Description |
|---------|--------|-------------|
| `ACAS` | Main Menu | System entry point, access to all modules |
| `irs` | IRS/Nominal Ledger | Detailed transaction recording, audit trails |
| `general` | General Ledger | Chart of accounts, financial reporting |
| `sales` | Sales Ledger | Customer management, invoicing, receipts |
| `purchase` | Purchase Ledger | Supplier management, purchase orders |
| `stock` | Stock Control | Inventory management, stock movements |

---

## First-Time Setup

### Initial System Configuration

When you run ACAS for the first time:

1. **System Initialization**
   - The system will create `system.dat` automatically
   - If you see error "SY102 Read Err 1 = 23", see troubleshooting below

2. **Company Setup**
   - Enter your company name
   - Configure system parameters
   - Set up accounting periods

3. **Chart of Accounts**
   - Import default chart of accounts (optional)
   - Configure account structure

4. **Module Configuration**
   - Configure each ledger module
   - Set up analysis codes
   - Define user preferences

### Directory Structure

After installation, your system will have:

```
~/ACAS/                     # Data directory
├── system.dat              # System parameters file
├── archives/               # Archived backups
└── temp-backups/           # Temporary backups

~/bin/                      # Executables and libraries
├── ACAS                    # Main program
├── irs                     # IRS module
├── sales                   # Sales module
├── purchase                # Purchase module
├── stock                   # Stock module
├── general                 # General ledger
├── acas-run.sh            # Wrapper script
├── *.so                    # Shared libraries
└── acasbkup*.sh           # Backup scripts
```

---

## Troubleshooting

### Error: "SY102 Read Err 1 = 23"

**Cause:** `system.dat` file is missing or corrupted

**Solution:**

```bash
# Option 1: Create minimal system.dat
cd ~/ACAS
rm -f system.dat
cobc -x /Users/maxiarmesto/Desktop/applewood/applewood_demo/0_legacy_app/create-system-dat.cbl -o create-system-dat
./create-system-dat

# Option 2: Let ACAS create it (create empty file first)
touch ~/ACAS/system.dat
~/bin/acas-run.sh
```

### Error: "SY009 Environment variables not yet set up"

**Cause:** Environment variables are not configured

**Solution:**

```bash
# Use the wrapper script
~/bin/acas-run.sh

# OR set variables manually
export ACAS_LEDGERS="$HOME/ACAS"
export ACAS_BIN="$HOME/bin"
export COB_LIBRARY_PATH="$HOME/bin"
```

### Error: "module 'acas000' not found"

**Cause:** COBOL library path is not configured

**Solution:**

```bash
# Set the library path
export COB_LIBRARY_PATH="$HOME/bin:/Users/maxiarmesto/Desktop/applewood/applewood_demo/0_legacy_app/common"

# Verify .so files exist
ls -la ~/bin/*.so
```

### Terminal Size Error

**Cause:** Terminal is too small

**Solution:**

```bash
# Check terminal size
stty size
# Should show at least "24 80"

# Resize your terminal window to at least 80 columns x 24 lines
```

### Program Not Responding

**Cause:** Waiting for user input or terminal not interactive

**Solution:**

```bash
# Press Ctrl+C to exit

# Ensure you're running in an interactive terminal
# DO NOT run from scripts or batch processes
# Use Terminal.app or iTerm2
```

### Recompilation (if needed)

If you encounter persistent issues:

```bash
cd /Users/maxiarmesto/Desktop/applewood/applewood_demo/0_legacy_app

# Clean previous compilation
rm -f ~/bin/ACAS ~/bin/irs ~/bin/sales ~/bin/purchase ~/bin/stock ~/bin/general

# Recompile
./comp-all-no-rdbms.sh

# Reinstall
./install-ACAS-preinstalled.sh
```

---

## System Navigation

### Keyboard Shortcuts

- **Arrow Keys** - Move between fields
- **Enter** - Confirm selection / Proceed
- **Esc** - Cancel / Go back to previous screen
- **Tab** - Move to next field
- **Letter/Number Keys** - Select menu options

### Main Menu Options

When you run ACAS, you'll see the main menu:

```
ACAS System Menu

Select one of the following by letter:

(A) Nominal Ledger (IRS)
(B) Sales Ledger
(C) Purchase Ledger
(D) General Ledger
(E) Stock Control
(X) Exit to system
(Z) System Setup
```

### Tips for First-Time Users

1. **Start with System Setup (Z)**
   - Configure company information
   - Set up system parameters
   - Define accounting periods

2. **Set Up Chart of Accounts**
   - Use General Ledger (D) or IRS (A)
   - Import default accounts
   - Customize as needed

3. **Configure Analysis Codes**
   - Sales analysis codes
   - Purchase analysis codes
   - Stock categories

4. **Test with Sample Data**
   - Create test customers
   - Create test products
   - Process test transactions

---

## Important Notes

- **ACAS requires an interactive terminal** - It cannot run in batch mode
- **Single user recommended** - Multi-user support has known concurrency issues
- **Regular backups** - Use provided backup scripts in `~/bin/acasbkup*.sh`
- **Terminal requirement** - Minimum 80x24 characters
- **File-based system** - Uses COBOL indexed files (ISAM) for data storage

---

## Quick Reference Commands

```bash
# Run ACAS
~/bin/acas-run.sh

# Run specific module
~/bin/irs      # IRS Ledger
~/bin/sales    # Sales Ledger
~/bin/purchase # Purchase Ledger
~/bin/stock    # Stock Control
~/bin/general  # General Ledger

# Backup data
~/bin/acasbkup.sh

# Check system status
ls -la ~/ACAS/*.dat
stty size
echo $ACAS_LEDGERS
```

---

## System Information

- **Version:** 3.02+
- **Development:** Active (1976-2025)
- **COBOL Compiler:** GnuCOBOL 3.2.0+
- **Platform:** macOS, Linux
- **Architecture:** Modular COBOL system with 267+ programs

For more detailed documentation, see:
- `/ACAS-Manuals/` - User manuals
- `HOW_TO_RUN.md` - Runtime documentation
- `COMPREHENSIVE_TROUBLESHOOTING_GUIDE.md` - Detailed troubleshooting

---

**Status:** ✅ System is functional and ready to use on macOS
