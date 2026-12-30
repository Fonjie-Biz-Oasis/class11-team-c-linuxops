
# LinuxOps Monitoring Module

## Author
Abdoul - Monitoring Engineer

## Related Tickets
- #6: System health metrics
- #7: Health thresholds and alerts
- #8: Monitoring tests and documentation

## Overview

The monitoring module collects and displays system
health information on Linux servers.

## Features

- Hostname and current date
- CPU usage monitoring
- Memory usage monitoring
- Root disk usage monitoring
- Configurable warning and critical thresholds
- Resource health classification
- Recommended troubleshooting actions
- Configuration validation

## Requirements

- Linux / Ubuntu
- Bash
- sysstat (mpstat)
- free
- df
- awk
- ShellCheck for code validation

## Installation

Install the required packages:

```bash
sudo apt update
sudo apt install -y sysstat shellcheck
```

## Configuration

The monitoring module reads thresholds from the
configuration file specified by LINUXOPS_CONFIG.

Example configuration:

```ini
CPU_WARNING=80
CPU_CRITICAL=90

MEMORY_WARNING=80
MEMORY_CRITICAL=90

DISK_WARNING=80
DISK_CRITICAL=90
```

These values are example thresholds.

## Usage

Run the following commands from the repository root:

```bash
export LINUXOPS_CONFIG="$HOME/linuxops-test/monitoring.conf"
bash modules/monitoring.sh
```

The configuration file must exist and be readable.

## Health Status

| Status | Description |
|--------|-------------|
| OK | Usage is below the warning threshold |
| WARNING | Usage has reached the warning threshold |
| CRITICAL | Usage has reached the critical threshold |

## Expected Output

```text
LinuxOps Health Monitor

Hostname: linuxops-lab
Date: Current system date
CPU Usage: 10.50%
Memory Usage: 25.30%
Disk Usage: 15%

Resource Health Status

CPU Status: OK
Memory Status: OK
Disk Status: OK

Recommended Actions

CPU: No action required.
Memory: No action required.
Disk: No action required.
```

Actual resource usage may vary.

## Exit Codes

| Code | Description |
|------|-------------|
| 0 | Monitoring completed successfully |
| 1 | Resource collection failed |
| 78 | Invalid or missing configuration |

A successful execution may still report WARNING
or CRITICAL resource statuses.

## Testing

### Syntax validation

```bash
bash -n modules/monitoring.sh
bash -n tests/test_monitoring.sh
```

### ShellCheck

```bash
shellcheck modules/monitoring.sh
shellcheck tests/test_monitoring.sh
```

### Automated tests

```bash
bash tests/test_monitoring.sh
```

### Test coverage

- Positive health report generation
- Missing configuration rejection
- Invalid CPU thresholds
- Invalid memory thresholds
- Invalid disk thresholds
- Repeated monitoring execution
- Configuration file integrity

## Expected Test Result

```text
All negative tests passed
All repeat-run tests passed
All monitoring tests passed
Exit code: 0
```

## Troubleshooting

| Problem | Recommended action |
|---------|-------------------|
| mpstat not found | Install sysstat |
| Configuration missing | Verify LINUXOPS_CONFIG |
| Invalid thresholds | Check configuration values |
| High CPU usage | Investigate processes using top |
| High memory usage | Investigate processes using free and top |
| High disk usage | Investigate disk usage using df and du |

## Pending Integration

- Shared configuration loader (Issue #11)
- Shared test runner and helpers (Issue #24)
- Deterministic health classification tests
- Final integration with the main toolkit
