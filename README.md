# 🗜️ Parameterizable RISC-Style Memory Management Unit (MMU)


A parameterizable, low-latency Memory Management Unit (MMU) engineered in synthesizable Verilog to process virtual-to-physical address translation mapping, page level security evaluation, and hardware table refilling. This design implements advanced micro-architectural controls—including a **4-Way Set-Associative Translation Lookaside Buffer (TLB)**, a **Tree-PLRU Cache Eviction Scheme**, and a **Hardware Page-Table Walker (PTW) FSM**—to isolate active computing workspaces and enforce strict privilege domain restrictions in high-performance application chips. This project serves as a comprehensive digital design portfolio asset demonstrating virtual memory frameworks, priority hazard handling, and exhaustive simulation-based timing verification.

---

## 🚀 Overview

In modern CPU micro-architecture, the Memory Management Unit (MMU) is the foundational boundary managing process address isolation, kernel protection, and hardware virtualization layers. In multi-tenant enterprise configurations and power-conscious edge computing platforms, translation latency bottlenecks and exception penalties are critical architectural key performance indicators (KPIs).

Traditional firmware or software translation methods introduce unacceptable CPU cycle overheads when handling cache refills and exception checks. Processing translations without dedicated hardware structures slows performance and exposes system processes to memory corruption or security breaches.

This project addresses these processing constraints by deploying a high-speed hardware translation and security enforcement matrix:

1. **4-Way Set-Associative Cache Array:** The translation cache operates across multiple concurrent tag comparators to deliver single-cycle physical address resolution for active page frames.
2. **Hardware Page-Table Refill Walker:** A multi-state execution engine responds to translation cache misses by fetching entries directly from system memory, removing software loop latency.
3. **Privilege & Space Security Interlocks:** Combinational protection structures evaluate memory transactions against active page table properties (`Valid`, `Read`, `Write`, `Execute`, `User`) to isolate user programs from kernel space.

### ✨ Key Features
* **Parameterizable Architecture Geometry:** Variable address footprints (`VAW` and `PAW` width settings) and scalable entry constraints manageable via standard top-level configurations.
* **Context-Aware Mapping Isolation:** Supports 8-bit Address-Space Identifier (ASID) tags inside matching pipelines to prevent costly global cache flushes during thread switches.
* **Granular Exception Boundaries:** Direct hardware flags to identify exact exception conditions, including page access preservation faults and instruction space boundary exceptions.
* **Low-Power Gating Channels:** Clock-enable safety gates isolate internal structures and freeze active status elements when the system is idle.
* **Self-Checking Verification Rigor:** Complemented by a self-checking testbench that validates corner cases, privilege violations, and table refilling flows under active load profiles.

---

## 🛠️ Tech Stack
* **Language Framework:** Verilog HDL (IEEE 1364-2001 Standard Compliant)
* **Verification & Simulation Core:** Icarus Verilog Compiler (`iverilog`), GTKWave Visual Signal Tracer
* **Synthesis & Implementation Suite:** Yosys Open Synthesis Engine / AMD Xilinx Vivado Suite

---

## 🏗️ Project Structure
```text
MMU-Design-Verilog-HDL/
├── rtl/                        # Synthesizable Register-Transfer Level Modules
│   ├── tlb.v                   # 4-way set-associative translation lookaside cache with PLRU
│   ├── perm.v                  # Access validation unit tracking read/write/execute rights
│   ├── ptw.v                   # Autonomous hardware page table walker FSM engine
│   └── mmu.v                   # Master structural system top-level interconnect core
├── tb/                         # Functional Verification & Test Stimulus Suites
│   ├── mem_bram.v              # Preloaded single-cycle synchronous memory model block
│   └── mmu_tb.v                # Self-checking behavioral reference oracle testbench
├── constraints/                # Target Floorplanning Board Resource Map Constraints
│   └── pins.xdc                # Vivado hardware physical pin mapping configuration rules
├── simulation/                 # Local Compiled Simulation Binaries Sandbox
│   └── mmu_sim                 # Executable simulation snapshot runtime artifact
├── waveforms/                  # Storage Sandbox for Value Change Dump System Logs
│   └── mmu.vcd                 # Exported simulation timing tracks for wave analysis
├── reports/                    # Circuit utilization data and inferred area sheets
├── images/                     # Visual presentation captures and portfolio assets
├── docs/                       # Architectural reference logs and interview prep indexes
├── requirements.txt            # Operational python linting environment blueprints
└── .gitignore                  # Custom tool runtime tracking metrics