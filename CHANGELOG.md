# Changelog

Notable changes to Support Diagnostic are documented in this file.

The format follows the categories of [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). The project is currently in alpha development; interfaces and report formats may change between releases.

## [0.6.0-alpha]

### Added

- Standalone HTML diagnostic reports with Overview, System, Hardware, Network, Services, and Event Logs tabs.
- Light, dark, and automatic report themes, with preference persistence where supported by the browser.
- Responsive report layouts and print styles.
- JSON report export and import.
- Plain-text report export and clipboard copying for support tickets.
- CLI parameters for display mode, export formats, destination directory, and automatic HTML report opening.
- Timestamped filenames for exporting multiple formats from a single diagnostic run.
- Hardware and network collection success indicators.
- ICMP latency evaluation with configurable rule thresholds.
- Expanded formatting, grouping, and summary tests, plus an automatic test runner.

### Changed

- Centralized date, duration, size, percentage, latency, and count formatting.
- Localized diagnostic status, interface status, DHCP, and boolean labels in French.
- Standardized missing-value presentation and singular/plural labels.
- Improved network diagnostics to distinguish inactive interfaces from unknown states.
- Improved connectivity rules to distinguish collection failures, packet loss, unreachable destinations, and unavailable latency measurements.
- Improved report readability and status contrast.

### Fixed

- Recursive loading of HTML report components.
- Handling of failed hardware and network collections.
- Storage usage percentage precision in HTML reports.
- Test dependency loading and incorrect summary test expectations.
- Test runner failure reporting when execution errors occur.
- CLI destination validation before diagnostic collection.
- UTF-8 compatibility of updated CLI and test scripts with Windows PowerShell 5.1.

## [0.5.0-alpha]

### Added

- Gateway and external destination ICMP connectivity checks, packet loss, and response time measurements.
- DNS resolution checks.
- Windows service diagnostics.
- Windows System and Application event log analysis.
- Category-specific diagnostic rules and expanded console integration.

## [0.4.0-alpha]

### Added

- Global diagnostic summary.
- Centralized console status colors and measured value formatting.
- Grouping of redundant skipped results.
- Reusable test helpers and initial summary and grouping tests.

## [0.3.0-alpha]

### Added

- Network adapter and IPv4 configuration collection.
- APIPA, default gateway, and default route analysis.
- Summary and Detailed console display modes.

## [0.2.0-alpha]

### Added

- Diagnostic engine and reusable rule architecture.
- Memory usage and storage space analysis.
- Threshold-based evaluation.

## [0.1.0-alpha]

### Added

- Initial system, operating system, and hardware information collection.
