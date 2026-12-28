# Support Diagnostic

A lightweight, modular PowerShell diagnostic tool designed for IT support technicians working in Windows environments.

## Overview

Support Diagnostic provides an initial assessment of a Windows workstation by collecting system, hardware, network, Windows service, and event log information, evaluating diagnostic rules, and presenting the results in a structured console interface or exporting them as HTML, JSON, and plain-text reports.

The project aims to simplify troubleshooting, reduce repetitive manual checks, and help IT support technicians identify potential issues.

Support Diagnostic is strictly diagnostic. It does not modify system settings or perform automatic repairs. Active connectivity checks generate ICMP requests and DNS queries.

## Current Version

**v0.7.0-alpha**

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
- Configurable memory usage and available disk space thresholds through the user configuration file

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
- Configurable Internet destination, DNS test domain, ICMP packet count, timeout, and latency thresholds

### Windows Service Diagnostics

- Collection of a configurable list of monitored Windows services
- Service availability and current state
- Service startup mode
- Service process identifiers and exit codes
- Detection of stopped automatic services
- Evaluation of manual, disabled, and transitional service states

### Windows Event Log Analysis

- Collection of configurable Windows event logs (System and Application by default)
- Configurable event levels (Critical and Error by default) and collection period (24 hours by default)
- Unexpected shutdown event detection
- Hardware error event detection
- Storage error event detection
- Application crash and hang event detection
- Recurring error event detection with a configurable occurrence threshold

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
- French and English diagnostic labels, messages, date and number formatting, and singular/plural labels

### Reporting

- Standalone HTML reports with embedded styles and scripts
- Six tabs: Overview, System, Hardware, Network, Services, and Event Logs
- Light, dark, and automatic themes, with a configurable initial theme and interactive theme switching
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
- Automatic or explicit selection of the output language
- Explicit CLI arguments take precedence over the user configuration

### Localization

- French (`fr-FR`) and English (`en-US`) console and report presentation
- Automatic language selection based on the Windows UI culture, with English fallback when no supported language matches
- Localized collector warnings, CLI messages, report labels, and diagnostic result messages
- Diagnostic results retain language-independent identifiers and status values

### Configuration

- Optional INI-style user configuration with built-in defaults
- 21 settings across General, Memory, Storage, Network, EventLogs, Services, and Reporting
- Typed validation of values, supported options, lists, and threshold consistency
- Documented configuration template and CLI override support

### Testing

- Reusable test assertions
- Diagnostic summary tests
- Skipped result grouping tests
- Formatting and localization tests
- Configuration parsing, validation, and end-to-end parameter propagation tests
- Automatic test suite discovery and execution with a consolidated failure summary
- Edge case validation for selected components
- No external testing framework required

The v0.7 development test run passed all 20 test suites. Automated coverage remains partial; the passing suites do not replace manual Windows compatibility, report rendering, and failure-scenario checks.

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

Selected files and directories are shown below.

```text
Support-Diagnostic/
|
|-- Configuration/
|   |-- Defaults.conf
|   |-- Parser.ps1
|   |-- Schema.ps1
|   |-- Validation.ps1
|   `-- Configuration.ps1
|
|-- Localization/
|   `-- Localization.ps1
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
|   |-- Result.ps1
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
|   |-- Formatting.Tests.ps1
|   |-- Parser.Tests.ps1
|   |-- Validation.Tests.ps1
|   |-- Configuration.Tests.ps1
|   |-- ConfigurationIntegration.Tests.ps1
|   `-- ...
|
|-- SupportDiagnostic.psm1
|-- SupportDiagnostic.ps1
|-- support-diagnostic.conf.example
|-- CHANGELOG.md
`-- README.md
```

## Architecture

Support Diagnostic follows a modular architecture based on separation of responsibilities. Configuration is resolved before diagnostic execution, and localization is applied to user-facing messages and presentation.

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

### Configuration

Responsible for parsing the INI-style files, merging user overrides with built-in defaults, converting values to the expected types, and validating the configuration before use.

### Localization

Responsible for selecting the language and resolving translated messages, labels, and formatting conventions.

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
.\SupportDiagnostic.ps1 -Language en-US
```

### Export Reports

```powershell
.\SupportDiagnostic.ps1 -OutputFormat Html -OpenReport
.\SupportDiagnostic.ps1 -ViewMode Summary -OutputFormat Html,Json,Txt -OutputPath ".\reports"
```

| Parameter | Description | Built-in default |
|-----------|-------------|------------------|
| `-ViewMode` | `Detailed` or `Summary` | `Detailed` |
| `-OutputFormat` | One or more of `Html`, `Json`, `Txt` | No export |
| `-OutputPath` | Destination directory for exported reports | Current directory |
| `-OpenReport` | Open the HTML report after export; requires `Html` | Disabled |
| `-Language` | `Auto`, `en-US`, or `fr-FR` | `Auto` |

These defaults can be customized in the user configuration file. Explicit CLI values override the corresponding settings, including an explicit `-OpenReport:$false`.

All requested formats share the same diagnostic data and timestamp. Example filename: `diagnostic_2026-01-15_14-30-45.html`.

### Configure Support Diagnostic

The CLI works without a user configuration file. The built-in defaults are defined in `Configuration/Defaults.conf`.

To customize the settings, create a local configuration file in the project root:

```powershell
Copy-Item -LiteralPath .\support-diagnostic.conf.example -Destination .\support-diagnostic.conf
```

If a personal configuration already exists, edit it instead of overwriting it. Open the file and uncomment only the settings to override. The example is documented; no changes to the built-in defaults or PowerShell source files are required.

The configuration uses INI-style sections and `Key = Value` entries. Blank lines and full-line comments starting with `#` or `;` are ignored. Lists use comma-separated values, booleans use `true` or `false`, and decimal numbers use a period as the separator. Inline comments are not supported. An empty `OutputFormats` list disables automatic exports.

For example, the following configuration selects English, customizes the memory thresholds, and automatically creates light-themed HTML and JSON reports:

```ini
[General]
Language = en-US

[Memory]
WarningThreshold = 75
ErrorThreshold = 90

[Reporting]
ViewMode = Summary
OutputFormats = Html, Json
OutputPath = .\reports
OpenReport = false
Theme = Light
```

The precedence for CLI execution is:

1. Built-in defaults from `Configuration/Defaults.conf`.
2. Settings explicitly defined in the optional root-level `support-diagnostic.conf`.
3. Explicit CLI arguments for the settings exposed by the CLI.

For instance, `-Language fr-FR -ViewMode Detailed -OutputFormat Txt` overrides the corresponding file settings for that invocation. The theme is selected through `Reporting.Theme`, not a CLI `-Theme` argument. A configured `OpenReport = true` only applies when HTML export is selected; an explicit `-OpenReport` without HTML is an error.

Invalid or unknown sections or keys, duplicate declarations in the same file, unsupported values, and inconsistent thresholds are rejected. The configuration is loaded and validated before the diagnostic starts. The CLI overrides do not bypass configuration-file validation.

#### Available settings

| Setting | Type | Built-in default | Description |
|---------|------|------------------|-------------|
| `General.Language` | String | `Auto` | Output language: Auto, en-US, or fr-FR. |
| `Memory.WarningThreshold` | Number | `80` | Memory usage warning threshold (%). |
| `Memory.ErrorThreshold` | Number | `95` | Memory usage error threshold (%). |
| `Storage.WarningThreshold` | Number | `20` | Available disk space warning threshold (%). |
| `Storage.ErrorThreshold` | Number | `10` | Available disk space error threshold (%). |
| `Network.InternetDestination` | String | `1.1.1.1` | Destination of the external ICMP check. |
| `Network.DNSDomain` | String | `example.com` | Domain used for DNS resolution testing. |
| `Network.PingCount` | Integer | `2` | Number of ICMP requests per destination (1–10). |
| `Network.PingTimeout` | Integer | `1000` | Timeout per ICMP request, in milliseconds (100–10000). |
| `Network.LatencyWarningThreshold` | Number | `150` | ICMP latency warning threshold (ms). |
| `Network.LatencyErrorThreshold` | Number | `500` | ICMP latency error threshold (ms). |
| `EventLogs.Hours` | Integer | `24` | Event collection period, in hours (1–168). |
| `EventLogs.RecurringEventThreshold` | Integer | `5` | Minimum occurrences for recurring event detection. |
| `EventLogs.Levels` | Integer list | `1, 2` | Event severity levels (1 = Critical, 2 = Error). |
| `EventLogs.LogNames` | String list | `System, Application` | Windows event logs to collect. |
| `Services.MonitoredServices` | String list | `Dhcp, Dnscache, Spooler, EventLog, wuauserv, Winmgmt, BITS` | Windows service names to monitor. |
| `Reporting.ViewMode` | String | `Detailed` | Console display mode: Detailed or Summary. |
| `Reporting.OutputFormats` | String list | Empty | Automatic exports: Html, Json, Txt. |
| `Reporting.OutputPath` | String | `.` | Export destination; relative paths use the current working directory. |
| `Reporting.OpenReport` | Boolean | `false` | Open the exported HTML report automatically. |
| `Reporting.Theme` | String | `Auto` | Initial HTML theme: Auto, Light, or Dark. |

Memory and storage thresholds are percentages from 0 to 100. Memory usage and network latency increase in severity as their values increase, so their warning thresholds must be strictly lower than their error thresholds. Available disk space decreases in severity as free space increases, so the storage warning threshold must be strictly greater than its error threshold.

The default Internet destination generates real ICMP traffic and the DNS test generates DNS queries. Choose destinations authorized by your organization when customizing these checks.

To inspect the effective file-based configuration (before CLI overrides):

```powershell
Import-Module .\SupportDiagnostic.psm1 -Force
Get-SDConfiguration | ConvertTo-Json -Depth 10
```

Keep personal configuration files local to the workstation. The example file, not the personal configuration, is intended for sharing in the repository.

### Language Selection

The default `Auto` mode detects the Windows UI culture. The resolver first looks for an exact language match, then a supported language from the same language family, and falls back to English if neither exists.

```powershell
.\SupportDiagnostic.ps1 -Language Auto
.\SupportDiagnostic.ps1 -Language fr-FR
.\SupportDiagnostic.ps1 -Language en-US
```

An explicitly requested unsupported language is rejected. Windows-provided information and underlying system exception messages may remain in their original language.

### Run a Diagnostic through the Module

```powershell
Import-Module .\SupportDiagnostic.psm1 -Force

$Diagnostic = Invoke-SDDiagnostic

Show-SDDiagnostic -Diagnostic $Diagnostic
```

When using the module directly, pass the desired localization context explicitly to keep collection warnings, presentation, and exports consistent. A validated configuration can also be supplied explicitly:

```powershell
$Configuration = Get-SDConfiguration
$Localization = Get-SDLocalization -Language 'en-US' -FallbackLanguage 'en-US'

$Diagnostic = Invoke-SDDiagnostic -Configuration $Configuration -Localization $Localization
Show-SDDiagnostic -Diagnostic $Diagnostic -ViewMode Summary -Localization $Localization
```

The CLI resolves the language and reporting defaults automatically. Direct module calls use the parameters and defaults of each function, so pass presentation options explicitly when needed.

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

The HTML exporter accepts an explicit initial theme and localization context when called through the module:

```powershell
$Localization = Get-SDLocalization -Language 'en-US' -FallbackLanguage 'en-US'
Export-SDHtmlReport -Diagnostic $Diagnostic -Path ".\diagnostic.html" -Localization $Localization -Theme Dark
```

The report still allows interactive theme switching. Theme selections are not persisted to browser local storage; reopening or reloading a report starts from its embedded initial theme.

### Run Individual Connectivity Checks

```powershell
$NetworkInfo = Get-SDNetworkInfo

Get-SDGatewayConnectivity -NetworkInfo $NetworkInfo

Get-SDDNSConnectivity -DomainName "example.com"
Get-SDInternetConnectivity -Destination "1.1.1.1" -PacketsSent 2 -Timeout 1000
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
- Event log analysis covers the configured logs, levels, and collection period. Multiple events may describe the same incident, and detected events do not establish its root cause.
- Diagnostic reports and collected data may contain sensitive workstation information and should be reviewed before sharing.
- HTML reports use an embedded initial theme; manual theme choices are not persisted across report reloads.
- Timestamped filenames have second-level precision; repeated exports to the same directory within one second may collide.
- JSON reports do not yet have a versioned schema.
- Automated coverage and validation of failure scenarios remain incomplete.

## Running Tests

Run all test suites from the project directory:

```powershell
.\Tests\RunTests.ps1
```

The runner discovers test suites, continues after suite failures, and prints consolidated failure details and the final pass/fail summary. Individual `*.Tests.ps1` scripts can also be run directly. Configuration integration tests use temporary configuration files and simulated collectors and exports; test fixtures use fictional data. Save PowerShell source files containing non-ASCII characters as UTF-8 with BOM for Windows PowerShell 5.1.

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

### v0.7.0-alpha — Localization and Configuration

- [x] French and English localization with automatic language selection and English fallback
- [x] Localized diagnostic presentation, report output, CLI messages, and collector warnings
- [x] INI-style configuration parsing and merging
- [x] Typed configuration validation and threshold consistency checks
- [x] Configuration-driven memory, storage, connectivity, event log, and service diagnostics
- [x] Configuration-driven reporting and HTML initial theme
- [x] CLI precedence over applicable file settings
- [x] Documented user configuration example
- [x] Expanded localization, configuration, integration, and rule tests
- [x] Consolidated test failure details

### v1.0.0 — Stable Release

- [ ] Complete core diagnostic features
- [ ] Improved reliability and error handling
- [ ] Windows compatibility validation
- [ ] Complete documentation
- [ ] Stable diagnostic interface

## Project Status

Support Diagnostic is an independent learning and development project focused on Windows administration, IT infrastructure, PowerShell programming, and technical support automation.
