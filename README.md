# Support Diagnostic

**A modular, read-only Windows diagnostic tool built with PowerShell for IT support technicians.**

Support Diagnostic is a PowerShell-based tool designed to simplify workstation troubleshooting by collecting system, hardware, and network information and evaluating it through a set of diagnostic rules.

The project focuses on providing structured, actionable information to IT support technicians while keeping data collection, analysis, and presentation clearly separated.

> **Project status:** Work in progress — Version 1 under development.

## Overview

Troubleshooting a Windows workstation often requires running multiple commands, examining system information, and manually interpreting results.

Support Diagnostic aims to streamline this process by offering:

- Centralized system, hardware, and network information collection.
- Automated evaluation of common diagnostic indicators.
- Configurable warning and error thresholds.
- Structured diagnostic results with consistent status levels.
- Color-coded PowerShell console output.
- Summary and detailed display modes.
- A non-intrusive, read-only approach.

**The tool does not automatically modify system settings or perform corrective actions.**

## Features

### System Information

Collects general Windows workstation information, including:

- Computer name.
- Manufacturer and model.
- BIOS serial number and version.
- Windows edition, version, and build number.
- System architecture.
- Last boot time and system uptime.

### Hardware Information

Collects hardware and resource utilization data:

- Processor model.
- Physical core and logical processor counts.
- Total, available, and used physical memory.
- Memory utilization percentage.
- Storage volumes and capacities.
- Used and available disk space in GiB.
- Available disk space percentage.

### Network Information

Collects IPv4 network configuration and interface information:

- Network adapter names, descriptions, and connection states.
- IPv4 addresses and prefix lengths.
- Configured default gateways.
- DNS server addresses.
- DHCP configuration.
- Presence of IPv4 default routes per interface.

Default routes are matched to adapters using their interface indexes.

## Diagnostic Engine

Support Diagnostic evaluates collected information using independent diagnostic rules.

Each rule returns a structured PowerShell object containing information such as:

| Property | Description |
|---|---|
| `ID` | Unique identifier for the diagnostic rule type |
| `Status` | Diagnostic classification |
| `Target` | Resource or interface being evaluated |
| `Value` | Collected value |
| `Unit` | Measurement unit, when applicable |
| `Message` | Human-readable diagnostic description |

Additional properties may include thresholds, volume identifiers, or routing information.

### Diagnostic Status Levels

| Status | Meaning |
|---|---|
| `OK` | The condition meets the rule's criteria |
| `Warning` | A condition requires attention or investigation |
| `Error` | A critical threshold has been reached |
| `Unknown` | Insufficient, unavailable, or invalid information |
| `Info` | Informational result without an identified anomaly |
| `Skipped` | The check was intentionally skipped |

These statuses describe rule outcomes, not definitive diagnoses.

### Implemented Rules

**Hardware diagnostics**

| Rule ID | Description |
|---|---|
| `STORAGE_FREE_SPACE` | Evaluates available disk space for each volume |
| `MEMORY_USED` | Evaluates physical memory utilization |

**Network diagnostics**

| Rule ID | Description |
|---|---|
| `NETWORK_APIPA` | Detects APIPA IPv4 addresses on active interfaces |
| `NETWORK_GATEWAY` | Evaluates gateway presence against known requirements |
| `NETWORK_DEFAULT_ROUTE` | Checks consistency between configured gateways and IPv4 default routes |

Network rules account for inactive interfaces and avoid assuming that every active adapter requires a default gateway.

Virtual network adapters, VPN interfaces, and specialized network configurations may have valid configurations that differ from conventional physical network interfaces.

## Threshold Evaluation

Support Diagnostic uses a reusable threshold evaluation function:

`Get-SDThresholdStatus`

It supports two evaluation directions:

- `LowerIsWorse`: lower values indicate a more concerning condition.
- `HigherIsWorse`: higher values indicate a more concerning condition.

### Default Thresholds

| Metric | OK | Warning | Error |
|---|---|---|---|
| Available disk space | ≥ 20% | 10% to less than 20% | Less than 10% |
| Memory utilization | Less than 80% | 80% to less than 90% | ≥ 90% |

Thresholds can be overridden through the corresponding rule parameters.

Values outside the supported percentage range are classified as `Unknown`. Invalid threshold configurations trigger an exception.

These thresholds are configurable diagnostic indicators, not universal standards for Windows system health.

## Console Interface

Support Diagnostic provides a structured PowerShell console interface with colored diagnostic statuses.

The console presentation is separated from the collection and analysis components.

### Display Modes

**Summary mode**

Displays only results classified as:

- `Warning`
- `Error`
- `Unknown`

Sections with no matching results display an informational message.

**Detailed mode**

Displays every diagnostic result, including `OK`, `Info`, and `Skipped`.

This mode is useful for inspecting the complete diagnostic evaluation.

### Example Output

The following example illustrates the console structure in Summary mode.

All computer names, resources, addresses, and diagnostic conditions are fictional.

```text
SUPPORT DIAGNOSTIC — V1
─────────────────────────────────
[SYSTEME]
Poste                : WORKSTATION-01
Windows              : Microsoft Windows 11 Pro
Constructeur         : Example Manufacturer
UpTime               : 2 jours, 4 heures, 15 minutes

[MATERIEL]
        [ANALYSE MEMOIRE]
                Aucun résultat nécessitant une attention

        [STOCKAGE]
                [Warning] D: - Espace disque disponible faible

[RESEAU]
        [ANALYSE RESEAU]
                [Unknown] Virtual Adapter - Nécessité d'une passerelle indéterminée
```

The actual application currently uses French console messages. The README is written in English to make the project accessible to a broader audience.

## Project Architecture

Support Diagnostic follows a modular architecture based on separate responsibilities.

```text
Support-Diagnostic/
│
├── Collectors/
│   ├── System.ps1
│   ├── Hardware.ps1
│   └── Network.ps1
│
├── Core/
│   ├── Diagnostic.ps1
│   ├── Rules.ps1
│   └── Thresholds.ps1
│
├── Output/
│   ├── Console.ps1
│   ├── ConsoleWriter.ps1
│   └── Formatting.ps1
│
├── SupportDiagnostic.psm1
└── SupportDiagnostic.ps1
```

*The structure illustrates the project's modular organization. Component filenames may be adjusted as development progresses.*

### Collectors

Responsible for gathering information from Windows using native PowerShell commands and CIM/WMI classes.

Collectors do not determine diagnostic severity or perform corrective actions.

### Core

Contains the main diagnostic logic:

- `Diagnostic.ps1`: coordinates information collection and rule evaluation.
- `Rules.ps1`: defines individual diagnostic checks.
- `Thresholds.ps1`: contains reusable threshold evaluation logic.

The core layer produces structured results independently of console formatting.

### Output

Responsible for presenting diagnostic information:

- `Console.ps1`: organizes the final diagnostic interface.
- `ConsoleWriter.ps1`: provides reusable console output functions.
- `Formatting.ps1`: formats memory sizes, percentages, and durations.

This separation allows diagnostic rules to be extended without duplicating console presentation logic.

### PowerShell Module

`SupportDiagnostic.psm1` loads the project components and exposes public functions.

Internal helper functions remain accessible within the module without necessarily being exported.

## Requirements

- Windows 10 or Windows 11.
- Windows PowerShell 5.1.
- Native Windows networking and system management cmdlets.

The project is designed to avoid third-party PowerShell module dependencies.

Some information may be unavailable depending on the operating system, supported cmdlets, and execution permissions.

## Getting Started

### 1. Clone the Repository

```powershell
git clone <repository-url>
cd Support-Diagnostic
```

Replace `<repository-url>` with the repository's GitHub URL.

### 2. Import the Module

```powershell
Import-Module .\SupportDiagnostic.psm1 -Force
```

### 3. Run a Diagnostic

```powershell
$Diagnostic = Invoke-SDDiagnostic
```

The resulting object contains the collected information and diagnostic analyses.

### 4. Display the Results

**Detailed view**

```powershell
Show-SDDiagnostic -Diagnostic $Diagnostic -ViewMode "Detailed"
```

**Summary view**

```powershell
Show-SDDiagnostic -Diagnostic $Diagnostic -ViewMode "Summary"
```

### 5. Inspect Structured Data

Individual sections can be accessed directly:

```powershell
$Diagnostic.System
$Diagnostic.Hardware
$Diagnostic.Network
$Diagnostic.Analysis
```

For example, storage diagnostic results can be inspected using:

```powershell
$Diagnostic.Analysis.Storage |
    Format-Table Volume, Status, Value, Message -AutoSize
```

## Design Principles

### Read-Only Diagnostics

The tool gathers and analyzes information without automatically changing system settings, network configurations, or hardware parameters.

### Separation of Concerns

Information collection, diagnostic evaluation, orchestration, and console presentation are implemented as independent components.

### Structured Results

Diagnostic rules return PowerShell objects rather than formatted console strings, allowing the data to be reused by different output components.

### Reliable Handling of Missing Data

Unavailable information is distinguished from valid values.

For example, a failed route collection should not automatically be interpreted as confirmation that no default route exists.

### Extensibility

Reusable threshold evaluation, standardized diagnostic results, and generic console writers make it easier to introduce additional diagnostic checks.

## Development Status

| Component | Status |
|---|---|
| System information collection | Implemented |
| Hardware information collection | Implemented |
| Network information collection | Implemented |
| Storage diagnostic rules | Implemented |
| Memory diagnostic rules | Implemented |
| APIPA detection | Implemented |
| Gateway configuration analysis | Implemented |
| Default route analysis | Implemented |
| Configurable threshold evaluation | Implemented |
| Color-coded console output | Implemented |
| Summary and Detailed views | Implemented |
| Global diagnostic summary | Planned |
| Advanced DNS and DHCP diagnostics | Planned |
| Connectivity testing | Planned |
| Additional Windows health checks | Planned |
| TXT and JSON export | Planned |
| Support ticket report generation | Planned |
| Automated rule testing | Planned |

## Roadmap

### Phase 1 — Core Diagnostic Framework

Establish the foundational diagnostic architecture.

- [x] Modular PowerShell project structure.
- [x] System, hardware, and network collectors.
- [x] Structured diagnostic results.
- [x] Generic threshold evaluation.
- [x] Memory and storage rules.
- [x] Initial network diagnostic rules.
- [x] Console formatting and status colors.
- [x] Summary and Detailed views.

### Phase 2 — Diagnostic Improvements

Improve the usefulness and reliability of diagnostic results.

- [ ] Add global diagnostic status counts.
- [ ] Reduce redundant network results in console output.
- [ ] Improve handling of unknown network interface states.
- [ ] Add DNS configuration checks.
- [ ] Add DHCP configuration checks.
- [ ] Introduce network connectivity tests.
- [ ] Expand Windows system health diagnostics.

### Phase 3 — Reporting and Automation

Improve how technicians use and share diagnostic information.

- [ ] Export structured results to JSON.
- [ ] Export readable reports to TXT.
- [ ] Generate support ticket summaries.
- [ ] Add configurable diagnostic profiles.
- [ ] Implement automated tests for diagnostic rules.
- [ ] Improve error handling and logging.

The roadmap is indicative and may change as the project evolves.

## Limitations

Support Diagnostic is under active development.

Current limitations include:

- Network checks primarily focus on IPv4 configurations.
- Some rules require contextual information that cannot yet be determined automatically.
- A valid IP address or gateway configuration does not guarantee network connectivity.
- High resource utilization does not necessarily indicate a hardware or software failure.
- Diagnostic status levels are based on predefined rules and must be interpreted in context.
- Report export and automated testing are not yet implemented.

The tool is intended to assist IT support technicians, not replace professional troubleshooting and investigation.

## Privacy and Security

Support Diagnostic is designed to operate locally and does not intentionally transmit collected information to an external service.

Diagnostic output may contain sensitive system information, including computer names, serial numbers, IP addresses, and network configuration details.

Users should review and anonymize diagnostic information before sharing logs or reports publicly.

All examples in this README use fictional data.

## License

No open-source license has been selected yet.