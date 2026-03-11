# 🔍 EnumInstall — Recon & Enumeration Toolkit

> A modular Bash framework to install, configure, and run full enumeration workflows against single or multiple targets. Built for penetration testers and security researchers on Kali Linux / Debian / Ubuntu.

```
  ███████╗███╗   ██╗██╗   ██╗███╗███████╗ ██████╗ █████╗ ███╗   ██╗
  ██╔════╝████╗  ██║██║   ██║██╔╝██╔════╝██╔════╝██╔══██╗████╗  ██║
  █████╗  ██╔██╗ ██║██║   ██║██║ ███████╗██║     ███████║██╔██╗ ██║
  ██╔══╝  ██║╚██╗██║██║   ██║██║ ╚════██║██║     ██╔══██║██║╚██╗██║
  ███████╗██║ ╚████║╚██████╔╝██║ ███████║╚██████╗██║  ██║██║ ╚████║
  ╚══════╝╚═╝  ╚═══╝ ╚═════╝ ╚═╝ ╚══════╝ ╚═════╝╚═╝  ╚═╝╚═╝  ╚═══╝
```

---

## ⚠️ Legal Disclaimer

> **This toolkit is intended for authorized security testing and educational purposes only.**
> Using these tools against systems you do not own or have explicit written permission to test is **illegal** and unethical.
> The author assumes no liability for misuse. Always obtain proper authorization before scanning any target.

---

## 📁 Repository Structure

```
.
├── install_enum_tools.sh   # One-shot installer for all enumeration tools
├── enum_scan.sh            # Modular multi-target enumeration framework
└── README.md               # You are here
```

---

## 🚀 Quick Start

```bash
# 1. Clone the repo
git clone https://github.com/yourusername/enum-toolkit.git
cd enum-toolkit

# 2. Make scripts executable
chmod +x install_enum_tools.sh enum_scan.sh

# 3. Install all tools (requires root)
sudo bash install_enum_tools.sh

# 4. Run a scan
sudo bash enum_scan.sh -t 192.168.1.1
```

---

## 📦 Script 1 — `install_enum_tools.sh`

Installs a comprehensive set of reconnaissance and enumeration tools across four installation layers.

### What Gets Installed

| Layer | Tools |
|-------|-------|
| **APT packages** | nmap, masscan, gobuster, nikto, enum4linux, hydra, sqlmap, wpscan, smbclient, nbtscan, onesixtyone, snmpwalk, theHarvester, dirb, wfuzz, whatweb, hping3, arp-scan, netdiscover, ldap-utils, john, hashcat, exploitdb, and more |
| **Python (pip3)** | theHarvester, impacket, crackmapexec, bloodhound, dnspython, requests |
| **Go binaries** | subfinder, httpx, nuclei, ffuf, httprobe, assetfinder, gobuster (latest) |
| **Git clones → `/opt/`** | AutoRecon, dirsearch, enum4linux-ng, LinPEAS, EyeWitness, Sublist3r |
| **Wordlists** | SecLists, rockyou.txt |

### Usage

```bash
sudo bash install_enum_tools.sh
```

The script is idempotent — already-installed tools are skipped cleanly.

---

## 🔍 Script 2 — `enum_scan.sh`

A modular enumeration engine with 6 independent scan modules. Results are organized per-target with a summary report generated at the end.

### Modules

| Flag | Module | Tools Used |
|------|--------|-----------|
| `--ports` | Port Scanning | nmap (quick/full/UDP), masscan |
| `--dns` | DNS Enumeration | dig, subfinder, sublist3r, theHarvester |
| `--web` | Web Enumeration | nikto, gobuster/ffuf, whatweb, wpscan, sqlmap |
| `--smb` | SMB/Windows Enum | enum4linux, enum4linux-ng, smbclient, nbtscan, nmap SMB scripts |
| `--snmp` | SNMP Enumeration | onesixtyone, snmpwalk, nmap SNMP scripts |
| `--vuln` | Vulnerability Scan | nmap `--script vuln`, nuclei |
| `--all` | All modules | Everything above |

### Usage Examples

```bash
# Single IP
sudo bash enum_scan.sh -t 192.168.1.1

# Domain name
sudo bash enum_scan.sh -t example.com

# CIDR range
sudo bash enum_scan.sh -t 10.10.10.0/24

# Multiple individual targets
sudo bash enum_scan.sh -t 10.0.0.1 -t 10.0.0.2 -t 10.0.0.5

# Load targets from a file (one per line, # for comments)
sudo bash enum_scan.sh -f targets.txt

# Run only web and DNS modules
sudo bash enum_scan.sh -t example.com --web --dns

# Full scan with custom wordlist and thread count
sudo bash enum_scan.sh -t 192.168.1.1 --all -w /usr/share/seclists/Discovery/Web-Content/big.txt -T 100

# Custom output directory
sudo bash enum_scan.sh -t 192.168.1.1 -o /tmp/pentest_results
```

### Target File Format

```
# targets.txt — lines starting with # are ignored
192.168.1.1
192.168.1.50
10.0.0.1
example.com
```

### Output Structure

```
enum_results_20250311_142300/
├── SUMMARY_REPORT.txt          ← High-level findings overview
├── enum_scan.log               ← Full session log
├── 192.168.1.1/
│   ├── nmap_quick.txt
│   ├── nmap_full.txt
│   ├── nmap_udp.txt
│   ├── masscan.txt
│   ├── open_ports.txt
│   ├── gobuster_dir_http.txt
│   ├── nikto_http.txt
│   ├── whatweb_http.txt
│   ├── dns_records.txt
│   ├── subdomains_subfinder.txt
│   ├── enum4linux.txt
│   ├── smb_shares.txt
│   ├── snmp_walk.txt
│   └── nmap_vuln.txt
└── example.com/
    └── ...
```

---

## 🛠️ Requirements

| Requirement | Notes |
|-------------|-------|
| OS | Kali Linux (recommended), Ubuntu 20.04+, Debian 11+ |
| Shell | Bash 4.0+ |
| Privileges | Root (`sudo`) required for install and most scans |
| Python | Python 3.8+ |
| Go | 1.19+ (for Go-based tools — installed automatically) |
| Network | Internet access for installation; target access for scanning |

---

## 📋 All Flags Reference

```
TARGETS
  -t <target>     Single target (IP, CIDR range, or domain)
  -f <file>       File containing targets (one per line)

MODULES
  --ports         Port scanning only
  --web           Web enumeration
  --dns           DNS & subdomain enumeration
  --smb           SMB / Windows enumeration
  --snmp          SNMP enumeration
  --vuln          Vulnerability scanning
  --all           Enable all modules (default when no module flag given)

OPTIONS
  -o <dir>        Output directory (default: ./enum_results_<timestamp>)
  -w <wordlist>   Custom wordlist for directory brute-forcing
  -T <threads>    Thread count (default: 50)
  -h, --help      Show help
```

---

## 🧩 Easter Egg

```bash
python3 -c "import antigravity"
```

---

## 🤝 Contributing

Pull requests are welcome! To contribute:

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/new-module`
3. Commit your changes: `git commit -m 'Add new-module enumeration'`
4. Push to your branch: `git push origin feature/new-module`
5. Open a Pull Request

Ideas for new modules: LDAP enumeration, Kerberos/AS-REP roasting, OSINT aggregation, reporting to HTML/PDF.

---

## 📄 License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.

---

## ⭐ If this helped your workflow, drop a star!