# Support Diagnostic

A lightweight, modular PowerShell diagnostic tool designed for IT support technicians working in Windows environments.

## Overview

Support Diagnostic provides an initial assessment of a Windows workstation by collecting system, hardware, network, Windows service, and event log information, evaluating diagnostic rules, and presenting the results in a structured console interface or exporting them as HTML, JSON, and plain-text reports.

The project aims to simplify troubleshooting, reduce repetitive manual checks, and help IT support technicians identify potential issues.

Support Diagnostic is strictly diagnostic. It does not modify system settings or perform automatic repairs. Active connectivity checks generate ICMP requests and DNS queries.

## Current Version

**v0.6.0-alpha**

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

### Network Connectivity

- Default gateway ICMP connectivity checks
- External destination ICMP connectivity checks
- Sent and received packet counts
- Average ICMP response time
- Packet loss calculation
- DNS name resolution checks
- Resolved IPv4 addresses and DNS resolution duration
- ICMP execution error handling
- Packet loss and threshold-based latency evaluation
- Distinction between unavailable measurements and failed connectivity checks

### Windows Service Diagnostics

- Collection of selected Windows services
- Service availability and current state
- Service startup mode
- Service process identifiers and exit codes
- Detection of stopped automatic services
- Evaluation of manual, disabled, and transitional service states

### Windows Event Log Analysis

- System and Application event log collection
- Critical and error event analysis over a configurable time window (24 hours by default)
- Unexpected shutdown event detection
- Hardware error event detection
- Storage error event detection
- Application crash and hang event detection
- Recurring error event detection

### Diagnostic Engine

- Centralized diagnostic execution
- Reusable diagnostic rules organized by category
- Threshold-based evaluation
- Standardized diagnostic result objects
- Global diagnostic summary
- Diagnostic execution duration
- Collection failure tracking for hardware and network data
- Distinction between inactive and unknown network interface states

### Console Interface

- Structured diagnostic output
- Centralized status colors
- Summary and Detailed display modes
- Display of measured values and units
- Grouping of redundant skipped results
- Human-readable system information
- French status labels, date and number formatting, and singular/plural labels

### Reporting

- Standalone HTML reports with embedded styles and scripts
- Six tabs: Overview, System, Hardware, Network, Services, and Event Logs
- Light, dark, and automatic themes with browser-local preference persistence where supported
- Responsive layout and print styles
- JSON export and import for diagnostic data
- Plain-text reports suitable for support tickets, with clipboard copying through the module
- Timestamped filenames and multiple export formats from a single diagnostic run

### Command-Line Interface

- Summary and Detailed display modes
- Optional HTML, JSON, and TXT exports
- Custom report destination with automatic directory creation
- Optional automatic opening of the HTML report
- Argument and destination validation before diagnostic execution

### Testing

- Reusable test assertions
- Diagnostic summary tests
- Skipped result grouping tests
- Formatting and localization tests
- Automatic test suite discovery and execution
- Edge case validation for selected components
- No external testing framework required

Automated coverage remains partial. The release has been manually checked for CLI validation, report generation, HTML navigation, themes, print preview, and consistency across export formats.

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
|   |-- Network.ps1
|   |-- Services.ps1
|   |-- EventLogs.ps1
|   `-- Connectivity.ps1
|
|-- Core/
|   |-- Diagnostic.ps1
|   |-- Thresholds.ps1
|   |-- Summary.ps1
|   `-- Rules/
|       |-- Hardware.ps1
|       |-- Network.ps1
|       |-- Services.ps1
|       |-- EventLogs.ps1
|       `-- Connectivity.ps1
|
|-- Output/
|   |-- Console.ps1
|   |-- ConsoleWriter.ps1
|   |-- Formatting.ps1
|   `-- Grouping.ps1
|
|-- Reports/
|   |-- Json.ps1
|   |-- Text.ps1
|   |-- TextFormatting.ps1
|   |-- Html.ps1
|   |-- HtmlFormatting.ps1
|   |-- Html/
|   |   |-- Core/
|   |   |   |-- Assets.ps1
|   |   |   |-- Status.ps1
|   |   |   `-- Analysis.ps1
|   |   `-- Pannels/
|   |       |-- Overview.ps1
|   |       |-- System.ps1
|   |       |-- Hardware.ps1
|   |       |-- Network.ps1
|   |       |-- Services.ps1
|   |       `-- EventLogs.ps1
|   `-- Templates/
|       |-- index.html
|       |-- style.css
|       `-- main.js
|
|-- Tests/
|   |-- RunTests.ps1
|   |-- TestHelpers.ps1
|   |-- Summary.Tests.ps1
|   |-- Grouping.Tests.ps1
|   `-- Formatting.Tests.ps1
|
|-- SupportDiagnostic.psm1
|-- SupportDiagnostic.ps1
|-- CHANGELOG.md
`-- README.md
```

## Architecture

Support Diagnostic follows a modular architecture based on separation of responsibilities.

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
Output Layer / Report Export
```

### Collectors

Responsible for retrieving raw information from the Windows operating system and performing active network connectivity checks.

### Core

Responsible for coordinating diagnostic execution, evaluating rules, managing thresholds, and generating diagnostic summaries. Rules are separated into category-specific files.

### Output

Responsible for formatting, grouping, and displaying diagnostic results without modifying the original diagnostic data.

### Reports

Responsible for serializing diagnostic data and generating standalone HTML and plain-text reports. JSON reports can also be imported for later inspection.

### Tests

Responsible for validating individual components using simulated diagnostic data.

## Requirements

- Windows
- Windows PowerShell 5.1
- No external dependencies

Some system information and event logs may require additional permissions depending on the Windows environment.

Active network checks require access to the relevant destinations and should be performed in accordance with local network policies.

## Usage

Clone the repository and open a PowerShell terminal in the project directory.

### Run a Diagnostic from the CLI

```powershell
.\SupportDiagnostic.ps1
.\SupportDiagnostic.ps1 -ViewMode Summary
```

### Export Reports

```powershell
.\SupportDiagnostic.ps1 -OutputFormat Html -OpenReport
.\SupportDiagnostic.ps1 -ViewMode Summary -OutputFormat Html,Json,Txt -OutputPath ".\reports"
```

| Parameter | Description | Default |
|-----------|-------------|---------|
| `-ViewMode` | `Detailed` or `Summary` | `Detailed` |
| `-OutputFormat` | One or more of `Html`, `Json`, `Txt` | No export |
| `-OutputPath` | Destination directory for exported reports | Current directory |
| `-OpenReport` | Open the HTML report after export; requires `Html` | Disabled |

All requested formats share the same diagnostic data and timestamp. Example filename: `diagnostic_2026-01-15_14-30-45.html`.

### Run a Diagnostic through the Module

```powershell
Import-Module .\SupportDiagnostic.psm1 -Force

$Diagnostic = Invoke-SDDiagnostic

Show-SDDiagnostic -Diagnostic $Diagnostic
```

### Detailed Mode

Displays all diagnostic results, including informational and skipped results.

```powershell
Show-SDDiagnostic -Diagnostic $Diagnostic -ViewMode Detailed
```

### Summary Mode

Displays diagnostic results requiring attention, including warnings, errors, and unknown results.

```powershell
Show-SDDiagnostic -Diagnostic $Diagnostic -ViewMode Summary
```

### Export and Import through the Module

```powershell
Export-SDHtmlReport -Diagnostic $Diagnostic -Path ".\diagnostic.html"
Export-SDJsonReport -Diagnostic $Diagnostic -Path ".\diagnostic.json"
Export-SDTextReport -Diagnostic $Diagnostic -Path ".\diagnostic.txt"
Copy-SDTextReport -Diagnostic $Diagnostic

$ImportedDiagnostic = Import-SDJsonReport -Path ".\diagnostic.json"
Show-SDDiagnostic -Diagnostic $ImportedDiagnostic -ViewMode Summary
```

### Run Individual Connectivity Checks

```powershell
$NetworkInfo = Get-SDNetworkInfo

Get-SDGatewayConnectivity -NetworkInfo $NetworkInfo

Get-SDDNSConnectivity -DomainName "example.com"
```

The Internet connectivity collector accepts a destination through its `Destination` parameter. Use an authorized external test destination.

### Access Raw Diagnostic Data

Diagnostic results can also be accessed directly as PowerShell objects.

```powershell
$Diagnostic.System
$Diagnostic.Hardware
$Diagnostic.Network
$Diagnostic.Analysis
$Diagnostic.Analysis.Connectivity
$Diagnostic.Summary
```

Individual service and event log collectors can also be called directly.

```powershell
Get-SDServiceInfo
Get-SDEventLogInfo
```

## Example Output

The following shortened example uses entirely fictional diagnostic data. The global summary represents all evaluated rules, including results omitted from this excerpt.

```text
SUPPORT DIAGNOSTIC — V1
----------------------------------------

[SYNTHESE]
Total                : 24
Conforme             : 16
Avertissement        : 2
Erreur               : 0
Indéterminé          : 0
Ignoré               : 3
Information          : 3

[SYSTEME]
Poste                : DEMO-PC-01
Windows              : Microsoft Windows 11 Pro
Constructeur         : Example Manufacturer
UpTime               : 2 jours, 4 heures, 15 minutes

[MATERIEL]
    [ANALYSE MEMOIRE]
        [Avertissement] RAM - Utilisation de la mémoire élevée (84,6 %)

    [STOCKAGE]
        [Conforme] C: - Espace disque disponible suffisant (62,5 %)

[RESEAU]
    [ANALYSE RESEAU]
        [Conforme] Wi-Fi - Adresse IPv4 non APIPA (192.0.2.10)
        [Conforme] Wi-Fi - Passerelle par défaut configurée (192.0.2.1)
        [Conforme] Wi-Fi - Passerelle configurée et route par défaut présente (192.0.2.1)
        [Ignoré] Ethernet 1 - Contrôle ignoré : interface non active (3 contrôles ignorés)

    [CONNECTIVITÉ RÉSEAU]
        [Conforme] Wi-Fi - La destination répond correctement (0 %)
        [Conforme] Internet - La destination répond correctement (0 %)
        [Conforme] DNS - La résolution DNS fonctionne correctement (25 ms)
```

The global summary counts individual diagnostic rules, while the console interface groups redundant skipped results for better readability.

## Diagnostic Limitations

- ICMP connectivity checks do not establish that all Internet services are available. ICMP traffic may be blocked even when a destination is accessible through other protocols.
- Windows selects the outgoing network interface according to its routing configuration. Gateway checks do not explicitly bind ICMP requests to a specific adapter.
- DNS checks may benefit from the local resolver cache. Resolution duration is not necessarily the response time of a remote DNS server.
- Service diagnostics cover a selected set of Windows services rather than all installed services.
- Event log analysis covers selected critical and error events. Multiple events may describe the same incident, and detected events do not establish its root cause.
- Diagnostic reports and collected data may contain sensitive workstation information and should be reviewed before sharing.
- HTML theme persistence depends on browser support for local storage, particularly for local files.
- Timestamped filenames have second-level precision; repeated exports to the same directory within one second may collide.
- JSON reports do not yet have a versioned schema.
- Automated coverage and validation of failure scenarios remain incomplete.

## Running Tests

Run all test suites from the project directory:

```powershell
.\Tests\RunTests.ps1
```

The runner discovers test suites and reports failures, including execution errors. Individual `*.Tests.ps1` scripts can also be run directly. Tests use fictional data and do not depend on the actual configuration of the workstation. Save PowerShell source files containing non-ASCII characters as UTF-8 with BOM for Windows PowerShell 5.1.

## Development Principles

- Modular architecture
- Separation of responsibilities
- Read-only diagnostic operations
- Native Windows PowerShell compatibility
- Reusable diagnostic rules
- Consistent diagnostic result structure
- No external dependencies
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

- [x] Gateway connectivity checks
- [x] Internet connectivity checks
- [x] DNS resolution checks
- [x] Windows service diagnostics
- [x] Windows event log analysis
- [x] Category-specific diagnostic rule organization
- [x] Advanced diagnostic console integration

### v0.6.0-alpha — Reporting

- [x] JSON report export and import
- [x] TXT report export
- [x] Support ticket text report generation
- [x] Standalone HTML diagnostic report generation
- [x] Diagnostic report formatting and localization
- [x] Responsive layout, themes, and print styles
- [x] Command-line arguments for report export
- [x] Diagnostic reliability improvements
- [x] Expanded unit tests and test runner

### v1.0.0 — Stable Release

- [ ] Complete core diagnostic features
- [ ] Improved reliability and error handling
- [ ] Windows compatibility validation
- [ ] Complete documentation
- [ ] Stable diagnostic interface

## Project Status

Support Diagnostic is an independent learning and development project focused on Windows administration, IT infrastructure, PowerShell programming, and technical support automation.
