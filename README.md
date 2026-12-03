# Support Diagnostic

A lightweight, modular PowerShell diagnostic tool designed for IT support technicians working in Windows environments.

## Overview

Support Diagnostic provides an initial assessment of a Windows workstation by collecting system, hardware, and network information, evaluating diagnostic rules, and presenting the results in a structured console interface.

The project aims to simplify troubleshooting, reduce repetitive manual checks, and help IT support technicians identify potential issues.

Support Diagnostic is strictly diagnostic. It does not modify system settings or perform automatic repairs.

## Current Version

**v0.4.0-alpha**

The project is currently under active development. Features, diagnostic rules, and internal architecture may evolve between releases.

## Features

### System Information

- Computer name
- Manufacturer and model
- BIOS information
- Serial number
- Windows version and build
- System architecture
- Last boot time
- System uptime

### Hardware Diagnostics

- Processor information
- Physical and logical processor count
- Total, available, and used memory
- Memory usage analysis
- Storage capacity and usage
- Available disk space analysis
- Configurable rule thresholds within the source code

### Network Diagnostics

- Network adapter enumeration
- Interface status
- IPv4 configuration
- DHCP configuration
- DNS server configuration
- Default gateway configuration
- Default route detection
- APIPA address detection
- Network configuration consistency checks

### Diagnostic Engine

- Centralized diagnostic execution
- Reusable diagnostic rules
- Threshold-based evaluation
- Standardized diagnostic result objects
- Global diagnostic summary
- Diagnostic execution duration

### Console Interface

- Structured diagnostic output
- Centralized status colors
- Summary and Detailed display modes
- Display of measured values and units
- Grouping of redundant skipped results
- Human-readable system information

### Testing

- Reusable test assertions
- Diagnostic summary tests
- Initial skipped result grouping tests
- Edge case validation
- No external testing framework required

Automated test coverage is currently partial.

## Diagnostic Statuses

| Status | Description |
|--------|-------------|
| OK | No issue detected by the diagnostic rule |
| Warning | A potential issue requires attention |
| Error | A critical condition has been detected |
| Unknown | Insufficient information to evaluate the rule |
| Info | Informational result |
| Skipped | The diagnostic rule was not evaluated |

Diagnostic results are intended to assist troubleshooting and do not necessarily establish the root cause of an issue.

## Project Structure

```text
Support-Diagnostic/
|
|-- Collectors/
|   |-- System.ps1
|   |-- Hardware.ps1
|   `-- Network.ps1
|
|-- Core/
|   |-- Diagnostic.ps1
|   |-- Rules.ps1
|   |-- Threshold.ps1
|   `-- Summary.ps1
|
|-- Output/
|   |-- Console.ps1
|   |-- ConsoleWriter.ps1
|   |-- Formatting.ps1
|   `-- Grouping.ps1
|
|-- Tests/
|   |-- TestHelpers.ps1
|   |-- Summary.Tests.ps1
|   |-- Grouping.Tests.ps1
|   `-- Formatting.Tests.ps1
|
|-- SupportDiagnostic.psm1
|-- SupportDiagnostic.ps1
`-- README.md
```

## Architecture

Support Diagnostic follows a modular architecture based on
separation of responsibilities.

```text
Collectors
    |
    v
Diagnostic Engine
    |
    v
Diagnostic Rules
    |
    v
Diagnostic Results
    |
    +----> Global Summary
    |
    v
Output Layer
```

### Collectors

Responsible for retrieving raw information from the Windows
operating system.

### Core

Responsible for coordinating diagnostic execution, evaluating
rules, managing thresholds, and generating diagnostic summaries.

### Output

Responsible for formatting, grouping, and displaying diagnostic
results without modifying the original diagnostic data.

### Tests

Responsible for validating individual components using simulated
diagnostic data.

## Requirements

- Windows
- Windows PowerShell 5.1
- No external dependencies

Some system information may require additional permissions
depending on the Windows environment.

## Usage

Clone the repository and open a PowerShell terminal in the
project directory.

### Run a Diagnostic

```powershell
Import-Module .\SupportDiagnostic.psm1 -Force

$Diagnostic = Invoke-SDDiagnostic

Show-SDDiagnostic -Diagnostic $Diagnostic
```

### Detailed Mode

Displays all diagnostic results, including informational and
skipped results.

```powershell
Show-SDDiagnostic -Diagnostic $Diagnostic -ViewMode Detailed
```

### Summary Mode

Displays diagnostic results requiring attention, including
warnings, errors, and unknown results.

```powershell
Show-SDDiagnostic -Diagnostic $Diagnostic -ViewMode Summary
```

### Access Raw Diagnostic Data

Diagnostic results can also be accessed directly as PowerShell
objects.

```powershell
$Diagnostic.System
$Diagnostic.Hardware
$Diagnostic.Network
$Diagnostic.Analysis
$Diagnostic.Summary
```

## Example Output

The following example uses entirely fictional diagnostic data.

```text
SUPPORT DIAGNOSTIC — V1
----------------------------------------

[SYNTHESE]
Total                : 8
OK                   : 4
Warning              : 1
Error                : 0
Unknown              : 0
Skipped              : 3
Info                 : 0

[SYSTEME]
Poste                : DEMO-PC-01
Windows              : Microsoft Windows 11 Pro
Constructeur         : Example Manufacturer
UpTime               : 2 jours, 4 heures, 15 minutes

[MATERIEL]
    [ANALYSE MEMOIRE]
        [Warning] RAM - Utilisation de la mémoire élevée (84.6 %)

    [STOCKAGE]
        [OK] C: - Espace disque disponible suffisant (62.5 %)

[RESEAU]
    [ANALYSE RESEAU]
        [OK] Wi-Fi - Adresse IPv4 non APIPA (192.0.2.10)
        [OK] Wi-Fi - Passerelle par défaut configurée (192.0.2.1)
        [OK] Wi-Fi - Passerelle configurée et route par défaut présente (192.0.2.1)
        [Skipped] Ethernet 1 - Interface non active (3 contrôles ignorés)
```

The global summary counts individual diagnostic rules, while
the console interface groups redundant skipped results for
better readability.

## Running Tests

The currently implemented test scenarios can be executed directly
from PowerShell.

```powershell
.\Tests\Summary.Tests.ps1
.\Tests\Grouping.Tests.ps1
```

Tests use fictional data and do not depend on the actual
configuration of the workstation.

## Development Principles

- Modular architecture
- Separation of responsibilities
- Read-only diagnostic operations
- Native Windows PowerShell compatibility
- Reusable diagnostic rules
- Consistent diagnostic result structure
- Minimal external dependencies
- Progressive and incremental development
- No sensitive workstation data in documentation or test fixtures

## Roadmap

### v0.1.0-alpha — System Collection

- [x] System information collection
- [x] Operating system information
- [x] Hardware information collection

### v0.2.0-alpha — Diagnostic Engine

- [x] Diagnostic rule architecture
- [x] Memory usage analysis
- [x] Storage space analysis
- [x] Threshold evaluation

### v0.3.0-alpha — Network Diagnostics

- [x] Network adapter collection
- [x] IPv4 configuration analysis
- [x] APIPA detection
- [x] Default gateway analysis
- [x] Default route analysis
- [x] Summary and Detailed display modes

### v0.4.0-alpha — Diagnostic Improvements

- [x] Global diagnostic summary
- [x] Centralized status colors
- [x] Redundant skipped result grouping
- [x] Display of measured values and units
- [x] Reusable test helpers
- [x] Diagnostic summary tests
- [x] Initial grouping tests

### v0.5.0-alpha — Advanced Diagnostics

- [ ] Gateway connectivity checks
- [ ] Internet connectivity checks
- [ ] DNS resolution checks
- [ ] Windows service diagnostics
- [ ] Windows event log analysis

### v0.6.0-alpha — Reporting

- [ ] JSON report export
- [ ] TXT report export
- [ ] Support ticket report generation
- [ ] Diagnostic report formatting

### v1.0.0 — Stable Release

- [ ] Complete core diagnostic features
- [ ] Improved reliability and error handling
- [ ] Windows compatibility validation
- [ ] Complete documentation
- [ ] Stable diagnostic interface

## Project Status

Support Diagnostic is an independent learning and development
project focused on Windows administration, IT infrastructure,
PowerShell programming, and technical support automation.