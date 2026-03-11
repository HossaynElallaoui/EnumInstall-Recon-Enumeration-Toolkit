#!/bin/bash
# ============================================================
#  install_enum_tools.sh
#  Installs common enumeration / recon tools
#  Tested on: Kali Linux / Ubuntu / Debian
# ============================================================

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; NC='\033[0m'; BOLD='\033[1m'

banner() {
  echo -e "${CYAN}${BOLD}"
  echo "  ███████╗███╗   ██╗██╗   ██╗███╗   ███╗    ██╗███╗   ██╗███████╗████████╗ █████╗ ██╗     ██╗     "
  echo "  ██╔════╝████╗  ██║██║   ██║████╗ ████║    ██║████╗  ██║██╔════╝╚══██╔══╝██╔══██╗██║     ██║     "
  echo "  █████╗  ██╔██╗ ██║██║   ██║██╔████╔██║    ██║██╔██╗ ██║███████╗   ██║   ███████║██║     ██║     "
  echo "  ██╔══╝  ██║╚██╗██║██║   ██║██║╚██╔╝██║    ██║██║╚██╗██║╚════██║   ██║   ██╔══██║██║     ██║     "
  echo "  ███████╗██║ ╚████║╚██████╔╝██║ ╚═╝ ██║    ██║██║ ╚████║███████║   ██║   ██║  ██║███████╗███████╗"
  echo "  ╚══════╝╚═╝  ╚═══╝ ╚═════╝ ╚═╝     ╚═╝    ╚═╝╚═╝  ╚═══╝╚══════╝   ╚═╝   ╚═╝  ╚═╝╚══════╝╚══════╝"
  echo -e "${NC}"
  echo -e "  ${YELLOW}[~] Enumeration Tools Installer${NC}\n"
}

ok()   { echo -e "  ${GREEN}[✔]${NC} $1"; }
info() { echo -e "  ${CYAN}[*]${NC} $1"; }
warn() { echo -e "  ${YELLOW}[!]${NC} $1"; }
err()  { echo -e "  ${RED}[✘]${NC} $1"; }

check_root() {
  if [[ $EUID -ne 0 ]]; then
    err "Run as root: sudo bash $0"
    exit 1
  fi
}

install_apt_tools() {
  info "Updating apt repositories..."
  apt-get update -qq

  APT_TOOLS=(
    nmap           # Port scanner & service detection
    masscan        # High-speed port scanner
    nikto          # Web server scanner
    dirb           # Web content scanner
    gobuster       # Dir/DNS/vhost bruteforcer
    wfuzz          # Web fuzzer
    whatweb        # Web tech fingerprinter
    dnsutils       # DNS query tools (dig, nslookup)
    whois          # WHOIS lookups
    netcat-openbsd # nc – banner grabbing
    curl           # HTTP requests
    wget           # File retrieval
    enum4linux     # SMB/NetBIOS enumeration
    smbclient      # SMB shares access
    snmp           # SNMP queries
    onesixtyone    # SNMP scanner
    nbtscan        # NetBIOS scanner
    arp-scan       # ARP host discovery
    fping          # ICMP host sweep
    hping3         # Packet crafting
    traceroute     # Route tracing
    netdiscover    # ARP discovery
    ldap-utils     # LDAP queries
    finger         # Finger protocol
    hydra          # Login bruteforcer
    john           # Password cracker
    hashcat        # GPU password cracker
    sqlmap         # SQL injection tool
    wpscan         # WordPress scanner
    exploitdb      # Exploit-DB CLI (searchsploit)
    git            # Git (for pip installs)
    python3-pip    # Python packages
    ruby           # Ruby runtime
    golang-go      # Go runtime
  )

  for tool in "${APT_TOOLS[@]}"; do
    TOOL_NAME=$(echo "$tool" | awk '{print $1}')
    if dpkg -s "$TOOL_NAME" &>/dev/null; then
      ok "$TOOL_NAME already installed"
    else
      info "Installing $TOOL_NAME..."
      apt-get install -y -qq "$TOOL_NAME" && ok "$TOOL_NAME installed" || warn "$TOOL_NAME failed (may not exist in repo)"
    fi
  done
}

install_pip_tools() {
  info "Installing Python enumeration tools..."

  PIP_TOOLS=(
    "theHarvester"     # E-mail & subdomain harvester
    "dnspython"        # DNS library
    "requests"         # HTTP lib
    "impacket"         # SMB / Kerberos / RPC tools
    "crackmapexec"     # SMB/WinRM/SSH Swiss army knife
    "bloodhound"       # AD attack-path mapping ingestion
  )

  for pkg in "${PIP_TOOLS[@]}"; do
    info "pip: $pkg"
    pip3 install -q "$pkg" && ok "$pkg" || warn "$pkg failed"
  done
}

install_go_tools() {
  info "Installing Go-based tools..."

  if ! command -v go &>/dev/null; then
    warn "Go not found, skipping Go tools"
    return
  fi

  export GOPATH="$HOME/go"
  export PATH="$PATH:$GOPATH/bin"

  GO_TOOLS=(
    "github.com/OJ/gobuster/v3@latest"          # GoBuster (latest)
    "github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest"  # Subfinder
    "github.com/projectdiscovery/httpx/cmd/httpx@latest"             # HTTPx
    "github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest"        # Nuclei
    "github.com/tomnomnom/assetfinder@latest"                        # Asset finder
    "github.com/tomnomnom/httprobe@latest"                           # HTTP probe
    "github.com/ffuf/ffuf/v2@latest"                                 # FFUF fuzzer
  )

  for pkg in "${GO_TOOLS[@]}"; do
    TOOL_BIN=$(basename "${pkg%@*}")
    if command -v "$TOOL_BIN" &>/dev/null; then
      ok "$TOOL_BIN already installed"
    else
      info "go install: $TOOL_BIN"
      go install "$pkg" 2>/dev/null && ok "$TOOL_BIN installed" || warn "$TOOL_BIN failed"
    fi
  done
}

install_git_tools() {
  info "Cloning Git-based tools to /opt/..."
  mkdir -p /opt

  declare -A GIT_TOOLS=(
    ["dirsearch"]="https://github.com/maurosoria/dirsearch.git"
    ["enum4linux-ng"]="https://github.com/cddmp/enum4linux-ng.git"
    ["LinEnum"]="https://github.com/rebootuser/LinEnum.git"
    ["linenum"]="https://github.com/rebootuser/LinEnum.git"
    ["linpeas"]="https://github.com/carlospolop/PEASS-ng.git"
    ["AutoRecon"]="https://github.com/Tib3rius/AutoRecon.git"
    ["Sublist3r"]="https://github.com/aboul3la/Sublist3r.git"
    ["EyeWitness"]="https://github.com/FortyNorthSecurity/EyeWitness.git"
  )

  for name in "${!GIT_TOOLS[@]}"; do
    url="${GIT_TOOLS[$name]}"
    dest="/opt/$name"
    if [[ -d "$dest" ]]; then
      ok "$name already cloned at $dest"
    else
      info "Cloning $name..."
      git clone -q "$url" "$dest" && ok "$name cloned to $dest" || warn "$name clone failed"
    fi
  done
}

install_wordlists() {
  info "Setting up wordlists..."
  if [[ -d /usr/share/wordlists ]]; then
    ok "Wordlists directory already present (/usr/share/wordlists)"
  fi

  # SecLists
  if [[ ! -d /usr/share/seclists ]]; then
    info "Installing SecLists..."
    apt-get install -y -qq seclists && ok "SecLists installed" || {
      warn "apt SecLists failed, cloning from GitHub..."
      git clone -q https://github.com/danielmiessler/SecLists.git /usr/share/seclists && ok "SecLists cloned"
    }
  else
    ok "SecLists already present"
  fi

  # rockyou.txt
  ROCKYOU="/usr/share/wordlists/rockyou.txt"
  if [[ ! -f "$ROCKYOU" ]]; then
    [[ -f "${ROCKYOU}.gz" ]] && gunzip "${ROCKYOU}.gz" && ok "rockyou.txt extracted" || warn "rockyou.txt not found"
  else
    ok "rockyou.txt present"
  fi
}

summary() {
  echo ""
  echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
  echo -e "  ${GREEN}${BOLD}Installation complete!${NC}"
  echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
  echo ""
  echo -e "  ${YELLOW}Quick tool reference:${NC}"
  echo -e "  ${BOLD}nmap${NC}        → Port scanning & service detection"
  echo -e "  ${BOLD}gobuster${NC}    → Dir/DNS/vhost brute forcing"
  echo -e "  ${BOLD}nikto${NC}       → Web vulnerability scanning"
  echo -e "  ${BOLD}enum4linux${NC}  → SMB/Windows enumeration"
  echo -e "  ${BOLD}theHarvester${NC}→ E-mail / subdomain OSINT"
  echo -e "  ${BOLD}subfinder${NC}   → Subdomain discovery"
  echo -e "  ${BOLD}nuclei${NC}      → Template-based vuln scanning"
  echo -e "  ${BOLD}sqlmap${NC}      → SQL injection"
  echo -e "  ${BOLD}hydra${NC}       → Login brute forcing"
  echo -e "  ${BOLD}wpscan${NC}      → WordPress scanning"
  echo ""
  echo -e "  ${YELLOW}Run ${BOLD}./enum_scan.sh${NC}${YELLOW} to begin enumeration!${NC}"
  echo ""
}

# ── MAIN ──────────────────────────────────────────────────
check_root
banner
install_apt_tools
install_pip_tools
install_go_tools
install_git_tools
install_wordlists
summary