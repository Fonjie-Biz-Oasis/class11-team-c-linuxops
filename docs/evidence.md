# LinuxOps Project: Backup and Recovery Evidence

**Project:** Class 11 Team C LinuxOps
**Engineer:** RuthIme
**Assigned Module:** Backup and Recovery
**Feature Branch:** feature/backup-recovery

## 1. Project Objective

Develop a Bash-based Backup and Recovery module that integrates
with the team's LinuxOps automation toolkit.

The module must satisfy:

- FR-013: Create timestamped backups.
- FR-014: Verify backup integrity.
- FR-015: Restore backups safely.
- FR-016: Implement retention and scheduling.

## 2. Development Environment

- Operating System: Windows
- Code Editor: Visual Studio Code
- Terminal: Git Bash (UCRT64)
- Version Control: Git
- Repository: class11-team-c-linuxops

## 3. Development Progress

### Step 1: Clone the Team Repository

Command:

`git clone <TEAM_REPOSITORY_SSH_ADDRESS>`

Purpose:

Create a local copy of the team's existing GitHub repository.

Result:

Repository cloned successfully.

### Step 2: Create the Feature Branch

Command:

`git switch -c feature/backup-recovery`

Purpose:

Create an independent branch for developing the Backup and Recovery module.

Result:

Successfully switched to feature/backup-recovery.

### Step 3: Create the Module Directory

Command:

`mkdir -p modules`

Purpose:

Create a directory for the project's functional Bash modules.

Result:

Directory created successfully.

### Step 4: Create the Documentation Directory

Command:

`mkdir -p docs`

Purpose:

Create a dedicated directory for project documentation and evidence.

Result:

Directory created successfully.

### Step 5: Create the Evidence File

Command:

`touch docs/evidence.md`

Purpose:

Create a Markdown file to record development steps,
commands, test results, and troubleshooting.

Result:

Evidence file created successfully.

## 4. Backup and Recovery Implementation

Not started.

## 5. Test Evidence

Not started.

## 6. Problems Encountered and Solutions

No implementation problems recorded yet.

## 7. Lessons Learned

- Git branches allow independent feature development.
- Git tracks files rather than empty directories.
- Markdown provides a readable format for documenting work.


---------
### Step 6: Initialize the Backup Module

File: `modules/backup.sh`

Purpose:

Create the Bash script that will implement the Backup and Recovery requirements.

The script begins with a Bash shebang and comments identifying its purpose, maintainer, and associated functional requirements.

Result:

Created and saved the initial script header.

Status:

Implementation in progress. Backup functionality has not yet been added or tested.

--------
### Step 8: Define Backup Configuration Variables

File: `config/linuxops.conf.example`

Settings:
- `BACKUP_SOURCE`: Directory containing source data.
- `BACKUP_DESTINATION`: Directory for backup archives.
- `BACKUP_RETENTION_DAYS`: Number of days to retain backups.

Purpose:
Keep environment-specific paths and retention settings separate from the backup script.

Requirements:
FR-002, FR-013, FR-016.

Result:
Example configuration values added.

Status:
Configuration loading and backup functionality have not yet been implemented or tested.

### Step 9: Validate Required Configuration Variables

File: `modules/backup.sh`

Purpose:
Check that the required backup configuration variables are present.

Variables:
- BACKUP_SOURCE
- BACKUP_DESTINATION
- BACKUP_RETENTION_DAYS

Bash concept:
`${VARIABLE:?message}` reports an error if a required variable is unset or empty.

Requirements:
FR-002, FR-013, FR-016.

Result:
Added required-variable validation statements.

Status:
Not yet tested. Shared configuration loading and directory validation remain to be implemented.
### Step 10: Validate Backup Source Directory

File: `modules/backup.sh`

Purpose:
Prevent backup attempts when the configured source directory is missing or invalid.

Implementation:
Uses Bash's `-d` directory test, prints an error to standard error, and exits with status 1.

Requirement:
FR-013.

Result:
Source directory validation added.

Status:
Syntax checked. Functional behavior not yet tested.
### Step 11: Validate Backup Destination Directory

File: `modules/backup.sh`

Purpose:
Prevent backup creation when the configured destination directory does not exist.

Implementation:
Uses Bash's `-d` directory test, prints an error to standard error, and exits with status 1.

Requirement:
FR-013.

Result:
Destination directory validation added.

Status:
Syntax checked. Functional behavior not yet tested.
### Step 12: Generate Backup Timestamp

File: `modules/backup.sh`

Purpose:
Generate a date-and-time value for naming backup archives.

Implementation:
Uses Bash command substitution with the `date` command.

Requirement:
FR-013.

Status:
Timestamp generation added. Backup archive creation not yet implemented.
### Step 13: Define Backup Archive Filename

File: `modules/backup.sh`

Purpose:
Create a descriptive filename containing the backup timestamp.

Implementation:
Uses the BACKUP_TIMESTAMP variable and the .tar.gz extension.

Requirement:
FR-013.

Status:
Filename generation added. Archive creation and filename
collision protection have not yet been implemented or tested.
### Step 15: Check for Existing Backup Archives

File: `modules/backup.sh`

Purpose:
Detect an existing archive path before attempting backup creation.

Implementation:
Uses Bash conditional tests to detect existing files and symbolic links.

Requirement:
FR-013 and technical safeguards.

Status:
Initial collision check added.
Atomic overwrite protection and functional testing remain pending.
### Step 16: Enable Bash No-Clobber Protection

File: `modules/backup.sh`

Purpose:
Prepare the backup module to protect existing archive files
from accidental overwriting.

Implementation:
Enabled Bash's noclobber option using `set -C`.

Requirement:
FR-013 and technical safeguards.

Status:
No-clobber option added.
Protected archive creation and functional testing remain pending.
### Step 17: Implement Compressed Backup Creation

File: `modules/backup.sh`

Purpose:
Create a timestamped, gzip-compressed archive of the
configured backup source directory.

Implementation:
Uses tar with standard output redirection and Bash noclobber
protection to avoid overwriting existing regular files.

Requirement:
FR-013.

Status:
Archive creation code added.
Functional testing, incomplete-archive cleanup, and archive
verification remain pending.
### Step 18: Add Failed-Backup Cleanup

File: `modules/backup.sh`

Purpose:
Remove incomplete backup archives when archive creation fails.

Implementation:
Adds a failure-handling branch that checks for a regular
non-symlink archive file before attempting removal.

Requirement:
FR-013 and technical safeguards.

Status:
Initial cleanup logic added.
Ownership-safe cleanup and functional testing remain pending.
### Step 19: Prepare Local Backup Test Directories

Environment:
Windows Git Bash.

Commands:
- pwd
- mkdir -p test-data/source test-data/backups
- ls -l test-data/

Purpose:
Create isolated test directories for initial backup testing.

Requirement:
FR-013.

Status:
Local test environment prepared.
Functional backup execution and Linux acceptance testing remain pending.
### Step 21: Prepare Local Backup Configuration

Environment:
Windows Git Bash.

Files:
- config/linuxops.conf
- .gitignore

Purpose:
Configure local test source and destination directories
without modifying the shared example configuration.

Settings:
- BACKUP_SOURCE=test-data/source
- BACKUP_DESTINATION=test-data/backups
- BACKUP_RETENTION_DAYS=7

Requirement:
FR-002 and FR-013.

Status:
Local test configuration prepared.
Configuration loading and functional backup execution remain pending.
### Step 23: Verify Backup Archive Contents

Environment:
Windows Git Bash.

Command:
tar -tzf test-data/backups/*.tar.gz

Purpose:
Inspect the compressed backup archive without extracting it.

Expected files:
- source/file1.txt
- source/file2.txt
- source/folder with spaces/file3.txt

Requirement:
FR-013.

Status:
Archive contents listed successfully. All three expected
test files were present. Linux acceptance testing remains pending.

Actual Test Result:

Backup archive:
appdata-20261226-090733.tar.gz

Archive size:
269 bytes

Archive contents:
- source/
- source/file1.txt
- source/file2.txt
- source/folder with spaces/
- source/folder with spaces/file3.txt

Outcome:
PASS - All three expected test files were found inside
the compressed backup archive.

Environment:
Windows Git Bash.

Limitation:
Archive contents were listed successfully, but file integrity
and Linux acceptance testing have not yet been completed.

### Step 24: Test Repeated Backup Execution

Environment:
Windows Git Bash.

Commands:
- ls -lh test-data/backups/
- bash modules/backup.sh
- ls -lh test-data/backups/

Purpose:
Confirm that repeated execution creates a new timestamped
archive without removing the previous backup.

Requirement:
FR-013.

Expected Result:
Two separate backup archives should exist after the second run.

Actual Result:

First archive:
appdata-20261226-090733.tar.gz
Size: 269 bytes

Second archive:
appdata-20261226-092202.tar.gz
Size: 269 bytes

Outcome:
PASS - The second backup was created successfully.
Both timestamped archives exist in the destination directory.

Limitation:
Linux acceptance testing and archive integrity comparison
remain pending.

### Step 25: Test Missing Backup Source Directory

Environment:
Windows Git Bash.

Purpose:
Verify that the backup script rejects a nonexistent source directory.

Test Command:
export BACKUP_SOURCE="test-data/does-not-exist"
bash modules/backup.sh
echo $?

Expected Result:
- Clear error message identifying the missing source directory.
- Nonzero exit status.
- No backup archive created.

Actual Result:
The script displayed:
ERROR: Backup source directory does not exist: test-data/does-not-exist

Exit Status:
1

Outcome:
PASS - The script correctly rejected the nonexistent source directory
and stopped with a nonzero exit status.

Recovery:
Restored BACKUP_SOURCE to test-data/source using config/linuxops.conf.

Requirement:
FR-013.

Limitation:
Linux acceptance testing remains pending.

### Step 26: Test Missing Backup Destination

Environment:
Windows Git Bash.

Purpose:
Verify that the backup script rejects a nonexistent destination directory.

Test Commands:
- export BACKUP_DESTINATION="test-data/missing-backups"
- bash modules/backup.sh
- echo $?

Expected Result:
- Clear error message identifying the missing destination.
- Nonzero exit status.
- No new backup archive created.

Actual Result:
The script displayed:
ERROR: Backup destination directory does not exist: test-data/missing-backups

Exit Status:
1

Outcome:
PASS - The script correctly rejected the nonexistent destination
directory and stopped with a nonzero exit status.

Recovery:
Restored BACKUP_DESTINATION to test-data/backups using config/linuxops.conf.

Requirement:
FR-013.

Limitation:
Linux acceptance testing remains pending.

### Step 27: Verify Backup Integrity Using SHA-256

Environment:
Windows Git Bash.

Requirement:
FR-014.

Purpose:
Verify that a previously created backup archive matches
its saved SHA-256 checksum.

Backup Archive:
test-data/backups/appdata-20261226-090733.tar.gz

Checksum File:
test-data/backups/appdata-20261226-090733.tar.gz.sha256

Verification Command:
sha256sum -c test-data/backups/appdata-20261226-090733.tar.gz.sha256

Actual Result:
SHA-256 verification completed successfully.

Exit Status:
0

Outcome:
PASS - The backup archive matched its saved SHA-256 checksum.

Limitation:
This confirms checksum consistency but does not establish
backup completeness or successful restoration.

Linux acceptance testing remains pending.

### Step 28: Test Backup Corruption Detection Using SHA-256

Environment:
Windows Git Bash (UCRT64).

Requirement:
FR-014.

Purpose:
Verify that SHA-256 checksum verification detects a deliberately
modified backup archive and returns a nonzero exit status.

Original Backup:
test-data/backups/appdata-20261226-090733.tar.gz

Test Copy:
test-data/backups/appdata-corrupted-test.tar.gz

Test Preparation:
- Created a separate copy of the original backup archive.
- Appended test data to the copied archive.
- Preserved the original backup without modification.
- Created a checksum file containing the original SHA-256
  checksum but referencing the modified test copy.

Verification Command:
sha256sum -c test-data/backups/appdata-corrupted-test.tar.gz.sha256

Expected Result:
- Verification reports FAILED.
- A checksum mismatch warning is displayed.
- The command returns a nonzero exit status.

Actual Result:
test-data/backups/appdata-corrupted-test.tar.gz: FAILED
sha256sum: WARNING: 1 computed checksum did NOT match

Exit Status:
1

Outcome:
PASS - SHA-256 verification detected the deliberately
modified backup archive.

The command returned exit status 1, confirming that
the integrity verification failed as expected.

Safety:
The original backup archive was preserved.
Only the separate test copy was intentionally modified.

Limitation:
This test confirms that SHA-256 verification detects
a modified archive when compared against its original
checksum.

Integration into the backup module and Linux acceptance
testing remain pending.

### Step 29: Test Safe Backup Publication and Incomplete-Archive Cleanup
Environment:
Windows Git Bash (UCRT64).


Requirement:
FR-013.

Purpose:
Verify that the backup module safely publishes a completed
temporary archive and removes incomplete temporary archives
when backup creation fails.

Test 1: Successful Backup Publication

Command:
bash modules/backup.sh

Test Configuration:
BACKUP_SOURCE=test-data/source
BACKUP_DESTINATION=test-data/backups
BACKUP_RETENTION_DAYS=7

Expected Result:
- Temporary archive created.
- Compressed backup successfully generated.
- Final timestamped archive published.
- Temporary filename removed.
- Existing backup archives preserved.

Actual Result:
SUCCESS: Backup created: test-data/backups/appdata-20261228-070423.tar.gz

Final Archive:
appdata-20261228-070423.tar.gz

Archive Size:
269 bytes

Archive Contents:
- source/
- source/file1.txt
- source/file2.txt
- source/folder with spaces/
- source/folder with spaces/file3.txt

Outcome:
PASS - The backup was successfully published under its
final timestamped filename.

The temporary filename was removed, and previous backup
archives remained present.

Test 2: Simulated Archive Creation Failure

Test Configuration:
BACKUP_SOURCE=test-data/failure-test/source
BACKUP_DESTINATION=test-data/failure-test/backups
BACKUP_RETENTION_DAYS=7

Test Method:
Used an exported Bash function named tar to simulate
a partial archive write followed by exit status 1.

The real tar utility was not modified.

Expected Result:
- Backup creation failure detected.
- Clear error message displayed.
- Incomplete temporary archive removed.
- No final archive published.
- Nonzero exit status returned.

Actual Result:
ERROR: Backup creation failed. Removing incomplete temporary archive.

Exit Status:
1

Destination Inspection:
The isolated backup destination contained only:
- .
- ..

Outcome:
PASS - The simulated archive failure was detected.

The incomplete temporary archive was removed.
No final backup archive was published.

Safety:
The failure test used isolated test directories.
Existing backup archives were not modified.

Limitations:
- Failure testing used a simulated tar failure.
- Actual filesystem and permission failures remain untested.
- Linux acceptance testing remains pending.
- FR-014 automatic integrity verification remains pending.

## Step 30: FR-014 Automatic SHA-256 Integration and Recovery Work

**Maintainer:** RuthIme  
**Branch:** feature/backup-recovery  
**Status:** In progress; functional testing pending

### Objective

Integrate automatic SHA-256 checksum generation and verification into
`modules/backup.sh` while preserving the existing FR-013 backup safety controls.

### Work Performed

1. Reviewed the existing backup script and confirmed the FR-013 publication
   and cleanup structure.
2. Added the `BACKUP_CHECKSUM` variable to define the checksum filename.
3. Added protection against existing checksum paths.
4. Added temporary checksum file creation using `mktemp`.
5. Implemented initial SHA-256 checksum generation using `sha256sum`.
6. Added automatic checksum verification using `sha256sum -c`.
7. Added checksum publication using a hard link.
8. Added temporary checksum cleanup for several failure scenarios.
9. Performed repeated Bash syntax checks using `bash -n`.
10. Checked Git whitespace errors using `git diff --check`.

### Issue Encountered

VS Code became unresponsive during editing.

After reopening the workspace, inspection showed that part of the
FR-014 checksum integration code was missing.

A subsequent syntax check identified an unexpected `then` on line 2.
The accidental line was removed, and Bash syntax validation passed.

### Recovery Actions

Created local recovery copies:

- `modules/backup.sh.recovery-copy`
- `modules/backup.sh.fr014-work-in-progress`

These files are temporary recovery references and must not be
included in the project commit.

### Verification Results

- Bash syntax validation: PASS after recovery.
- Git whitespace check: PASS before the editor freeze.
- FR-014 functional testing: NOT PERFORMED.
- Linux acceptance testing: PENDING.

### Remaining Work

1. Restore a clean FR-013 baseline.
2. Rebuild the FR-014 checksum integration.
3. Review checksum failure cleanup and archive consistency.
4. Perform positive and negative functional tests.
5. Complete Linux acceptance testing.
6. Review and commit the completed implementation.

**Conclusion:** FR-014 integration was started, but the implementation
remains incomplete. No claim of functional acceptance is made.

## Step 31: FR-014 Automatic SHA-256 Functional Testing

**Maintainer:** RuthIme
**Branch:** feature/backup-recovery
**Status:** Initial functional tests passed; additional testing pending

### Objective

Validate automatic SHA-256 checksum generation and verification
in `modules/backup.sh`.

### Test Environment

- Windows Git Bash (UCRT64)
- Isolated test directory: `test-data/fr014-test/`
- Backup source: `test-data/fr014-test/source/`
- Backup destination: `test-data/fr014-test/backups/`
- Retention configuration: 7 days

### Test 1: Bash Syntax Validation

Command:

    bash -n modules/backup.sh

Result: PASS

No syntax errors were reported.

### Test 2: Git Whitespace Validation

Command:

    git diff --check

Result: PASS

No whitespace errors were reported.

### Test 3: Automatic Backup Creation and Integrity Verification

Command:

    bash modules/backup.sh

Generated archive:

    appdata-20261229-055731.tar.gz

Generated checksum:

    appdata-20261229-055731.tar.gz.sha256

Result:

    appdata-20261229-055731.tar.gz: OK
    SUCCESS: Backup created and integrity verified.

Test result: PASS

### Test 4: Independent Checksum Verification

Command:

    sha256sum -c test-data/fr014-test/backups/appdata-20261229-055731.tar.gz.sha256

Result:

    appdata-20261229-055731.tar.gz: OK

Test result: PASS

### Test 5: Corruption Detection

Created a separate copy of the successful archive:

    appdata-corrupted-test.tar.gz

Generated a matching checksum file before modifying the copy.

Appended test data to the copied archive to simulate corruption.

Verification command:

    sha256sum -c test-data/fr014-test/backups/appdata-corrupted-test.tar.gz.sha256

Result:

    appdata-corrupted-test.tar.gz: FAILED
    sha256sum: WARNING: 1 computed checksum did NOT match

Test result: PASS

The checksum verification detected the deliberately modified archive.

### Remaining Tests

1. Existing backup and checksum protection.
2. Temporary-file cleanup after failures.
3. Checksum generation and publication failure handling.
4. Archive and checksum consistency after partial failure.
5. Linux acceptance testing.

### Conclusion

FR-014 automatic checksum generation and verification passed
the initial isolated functional tests.

The deliberately corrupted archive was successfully detected.

FR-014 remains in progress until additional failure scenarios
and Linux acceptance testing are completed.

## Step 32: Test Backup Filename-Collision Protection

**Maintainer:** RuthIme
**Requirements:** FR-013, FR-014
**Environment:** Windows Git Bash (UCRT64)
**Status:** PASS

### Objective

Verify that an existing backup archive is not overwritten when a
second backup operation generates the same timestamped filename.

### Test Method

Created an isolated mock `date` command returning:

    20261229-200000

Used the mock only for the controlled backup execution.

### First Execution

Command:

    PATH="$PWD/test-data/fr014-test/mock-bin:$PATH" bash modules/backup.sh

Result:

    SUCCESS: Backup created and integrity verified.

Generated archive:

    appdata-20261229-200000.tar.gz

### Repeat Execution

Executed the same command again.

Result:

    ERROR: Backup archive already exists
    Exit status: 1

### Integrity Check After Rejected Execution

Command:

    sha256sum -c test-data/fr014-test/backups/appdata-20261229-200000.tar.gz.sha256

Result:

    appdata-20261229-200000.tar.gz: OK

### Conclusion

The backup script rejected a filename collision without overwriting
the existing archive.

The original archive remained valid after the rejected operation.

Linux acceptance testing remains pending.

## Step 33: Test Archive Creation Failure and Temporary-File Cleanup

**Maintainer:** RuthIme
**Requirements:** FR-013, FR-014
**Environment:** Windows Git Bash (UCRT64)
**Status:** PASS

### Objective

Verify that the backup script detects archive creation failures,
returns a nonzero exit status, and removes incomplete temporary files.

### Test Method

Created a test-only replacement for `tar` in:

    test-data/fr014-test/failure-bin/tar

The mock command printed:

    SIMULATED TAR FAILURE

and returned exit status 1.

### Failure Test

Command:

    PATH="$PWD/test-data/fr014-test/failure-bin:$PATH" bash modules/backup.sh

Result:

    SIMULATED TAR FAILURE
    ERROR: Backup archive creation failed.
    Backup exit status: 1

### Temporary Archive Cleanup

Command:

    find test-data/fr014-test/backups -maxdepth 1 -type f -name '.appdata-temp-*' -print

Result: No matching files found.

### Temporary Checksum Cleanup

Command:

    find test-data/fr014-test/backups -maxdepth 1 -type f -name '.appdata-sha256-temp-*' -print

Result: No matching files found.

### Conclusion

The backup script detected the simulated archive creation failure,
reported a nonzero exit status, and left no matching temporary files
in the isolated backup directory.

Additional failure scenarios and Linux acceptance testing remain pending.

## Step 34: Test Missing Backup Archive Detection

**Maintainer:** RuthIme
**Requirement:** FR-014
**Environment:** Windows Git Bash (UCRT64)
**Status:** PASS (manual checksum verification)

### Objective

Confirm that SHA-256 verification detects a missing backup archive
and returns a nonzero exit status.

### Test Method

Created a checksum test record referencing a nonexistent archive:

    missing-backup.tar.gz

### Verification Command

    sha256sum -c test-data/fr014-test/backups/missing-backup.tar.gz.sha256

### Result

    No such file or directory
    FAILED open or read
    sha256sum: WARNING: 1 listed file could not be read
    Verification exit status: 1

### Conclusion

Manual SHA-256 verification correctly detected the missing archive
and returned a nonzero exit status.

Integrated verification and Linux acceptance testing remain pending.

## Step 35: Test Checksum Publication Failure and Partial Backup Handling

**Maintainer:** RuthIme
**Requirements:** FR-013, FR-014
**Environment:** Windows Git Bash (UCRT64)
**Status:** PASS with documented limitation

### Objective

Verify that checksum publication failure is detected, temporary files
are cleaned up, and an incomplete published archive is reported.

### Test Method

Created a test-only replacement for `ln` in:

    test-data/fr014-test/ln-failure-bin/ln

The mock allowed archive publication but deliberately rejected
checksum publication.

### Failure Test

Command:

    PATH="$PWD/test-data/fr014-test/ln-failure-bin:$PATH" bash modules/backup.sh

Observed behavior:

    SIMULATED CHECKSUM PUBLICATION FAILURE
    ERROR: Checksum publication failed.
    WARNING: Archive was published without a verified checksum.
    WARNING: Incomplete backup archive remains at: ...

The script returned a nonzero exit status.

### Partial Backup Evidence

Published archive:

    appdata-20261229-205502.tar.gz

No corresponding published `.sha256` file was found.

### Temporary-File Cleanup

Commands:

    find test-data/fr014-test/backups -maxdepth 1 -type f -name '.appdata-temp-*' -print

    find test-data/fr014-test/backups -maxdepth 1 -type f -name '.appdata-sha256-temp-*' -print

Result: No matching temporary files found.

### Known Limitation

Archive publication and checksum publication are separate operations.

If checksum publication fails, the archive may remain without a
corresponding checksum file.

Such an archive must be treated as incomplete and unverified.

### Conclusion

The script detected the simulated checksum-publication failure,
preserved the incomplete archive, and cleaned up temporary files.

Linux acceptance testing and integrated toolkit verification remain pending.