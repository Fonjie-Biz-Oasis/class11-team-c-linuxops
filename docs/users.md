
# LinuxOps User Management Module

## Author
Engineer 2 - Soty
Role: Identity and Access Engineer

## Overview
The user management module automates Linux account
creation and account locking in an isolated lab.

## Functional Requirements

- FR-006: Create users with approved names and groups.
- FR-007: Lock departing user accounts safely.
- FR-008: Prevent duplicates and unauthorized privileges.
- FR-009: Record account changes without exposing passwords.

## Usage

### Create a user

bash modules/users.sh create lab_frank labusers

### Lock a user

bash modules/users.sh lock lab_frank

## Security Features

- Usernames must begin with lab_.
- Only the labusers group is approved.
- Duplicate accounts are prevented.
- Confirmation is required before account changes.
- No sudo privileges are explicitly granted.
- Locked accounts are also expired.
- Repeated locking is handled safely.
- Passwords are not recorded in audit messages.

## Exit Codes

| Code | Meaning |
|------|---------|
| 0 | Success |
| 1 | Warning or cancellation |
| 2 | Critical error |
| 3 | Invalid usage |

## Audit Logging

Current development log location:

~/users-practice/users.log

The log records timestamps, severity levels,
module names and operation messages.

## Automated Testing

Run from the repository root:

bash tests/test_users.sh

## Test Results

| Test | Result |
|------|--------|
| Bash syntax check | PASS |
| ShellCheck | PASS |
| Invalid username | PASS |
| Unauthorized group | PASS |
| Duplicate account | PASS |
| Nonexistent account | PASS |
| Already locked account | PASS |
| Missing arguments | PASS |

Total passed: 8
Total failed: 0

## Limitations

- Basic tests depend on prepared lab accounts.

- Shared team configuration integration is pending.
- Account locking does not terminate existing sessions.
- Further integration testing may be required.
- This module is intended for authorized lab accounts only.


## Local Ubuntu Verification

Environment: Ubuntu Server (linuxops-local)

| Security check | Result |
|---|---|
| Approved user creation | PASS |
| Approved group membership | PASS |
| Duplicate account prevention | PASS |
| Account locking | PASS |
| Account expiration | PASS |
| Repeated account locking | PASS |
| No unauthorized sudo privileges | PASS |
| Audit logging | PASS |
| Initial sensitive-information screening | PASS |
| Automatic test account cleanup | PASS |
| Bash syntax validation | PASS |
| ShellCheck (SC2329 excluded) | PASS |
| Basic automated tests | 8 passed, 0 failed |
| Advanced automated tests | 7 passed, 0 failed |

## Running Automated Tests

Run the basic tests:

    bash tests/test_users.sh

Run the advanced tests:

    bash tests/test_users_advanced.sh

## Test Evidence

- [Basic automated test results](evidence/users-test-results.txt)
- [Advanced automated test results](evidence/users-advanced-tests.txt)
- [Audit log](evidence/users-audit.log)

## Conclusion

The user management module was successfully tested
on a local Ubuntu virtual machine.

Functional requirements FR-006, FR-007, FR-008
and FR-009 have passed local functional testing.

A total of 15 basic and advanced test cases passed
with zero failures in the recorded test runs.

Final audit implementation review, team integration
and approval remain pending.
