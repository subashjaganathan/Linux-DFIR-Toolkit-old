# Linux DFIR Toolkit

> **This is the first version, kept for history.** Development moved to
> **[linux-dfir-toolkit](https://github.com/subashjaganathan/linux-dfir-toolkit)**, which has more collectors, tests and
> fixes. Use that one for real work.

An enterprise-grade, forensic-safe Linux Digital Forensics and Incident
Response (DFIR) toolkit designed for live response and post-incident
investigations.

This toolkit helps security teams collect high-value forensic artifacts
related to execution, persistence, credential access, network activity,
log tampering, and kernel-level compromise.

----------------------------------------------------------------------------------

## Purpose:

The toolkit is designed to:
- Support **live incident response** on Linux systems
- Enable **offline forensic analysis**
- Provide **structured evidence** for SOC and DFIR teams
- Maintain **forensic integrity** (read-only operations)

----------------------------------------------------------------------------------

## Key Features:

- Forensic-safe (read-only, no system modification)
- JSON output for automation and analysis
- SHA256 hashing for evidence integrity
- Covers userland and kernel-level threats
- Persistence correlation (Autoruns-style)
- Modular and extensible
- Suitable for enterprise environments

----------------------------------------------------------------------------------

## Output Location:

All scripts store collected artifacts under:

/var/tmp/dfir_collection/


Each script produces:
- Raw forensic artifacts
- JSON summaries (where applicable)
- SHA256 hash files
- Execution logs

----------------------------------------------------------------------------------

## Toolkit Structure

scripts/
├── host
│ └── SystemInfo.sh
├── execution
│ ├── ProcessInfo.sh
│ └── NetworkInfo.sh
├── persistence
│ ├── Crontabs.sh
│ ├── BootLoginScripts.sh
│ ├── HiddenFilesHome.sh
│ └── LinuxAutorunsSummary.sh
├── credentials
│ └── CollectSSHArtifacts.sh
├── logs
│ ├── Logs.sh
│ └── DetectTaintedLogs.sh
├── malware
│ ├── ExecutableHashes.sh
│ └── WebshellHashes.sh
└── kernel
├── KernelModuleCheck.sh
└── PreserveUnsignedKernelModules.sh



-------------------------------------------------------------------------------------

## Usage

Run individual scripts based on investigation requirements.

Example:

```bash
sudo ./SystemInfo.sh
sudo ./ProcessInfo.sh
sudo ./Crontabs.sh
sudo ./LinuxAutorunsSummary.sh
Root privileges are recommended for full visibility.

Forensic Safety:
 
1. All scripts are read-only
2. No file deletion or system modification
3. No service disruption
4. Safe for live response scenarios

MITRE ATT&CK Coverage: 

The toolkit covers multiple MITRE ATT&CK techniques including:

1. Execution
2. Persistence
3. Privilege Escalation
4. Credential Access
5. Defense Evasion

Kernel-level compromise:

Each script documents its DFIR purpose internally.

Author: Subash J
DFIR | Incident Response | Threat Hunting

⚠️ Disclaimer:

This toolkit is intended for authorized security investigations only.
The author is not responsible for misuse or unauthorized deployment.


----------------------------------------------------------------------------------