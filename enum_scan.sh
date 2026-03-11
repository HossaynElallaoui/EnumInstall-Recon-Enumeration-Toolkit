#!/bin/bash
# ============================================================
#  enum_scan.sh
#  Full enumeration workflow – single or multi-target
#  Usage:
#    ./enum_scan.sh -t 192.168.1.1
#    ./enum_scan.sh -t 192.168.1.0/24
#    ./enum_scan.sh -f targets.txt
#    ./enum_scan.sh -t example.com --web --dns --smb
# ============================================================

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; MAGENTA='\033[0;35m'; NC='\033[0m'; BOLD='\033[1m'

# ── Defaults ───────────────────────────────────────────────
TARGETS=()
TARGET_FILE=""
OUTPUT_DIR="./enum_results_$(date +%Y%m%d_%H%M%S)"
DO_PORTSCAN=true
DO_WEB=true
DO_DNS=true
DO_SMB=true
DO_SNMP=true
DO_VULN=false
WORDLIST="/usr/share/seclists/Discovery/Web-Content/common.txt"
[[ ! -f "$WORDLIST" ]] && WORDLIST="/usr/share/wordlists/dirb/common.txt"
THREADS=50
PORTS="21,22,23,25,53,80,110,111,135,139,143,443,445,993,995,1723,3306,3389,5900,8080,8443"

# ── Helpers ────────────────────────────────────────────────
banner() {
  echo -e "${MAGENTA}${BOLD}"
  echo "  ███████╗███╗   ██╗██╗   ██╗███╗███████╗ ██████╗ █████╗ ███╗   ██╗"
  echo "  ██╔════╝████╗  ██║██║   ██║██╔╝██╔════╝██╔════╝██╔══██╗████╗  ██║"
  echo "  █████╗  ██╔██╗ ██║██║   ██║██║ ███████╗██║     ███████║██╔██╗ ██║"
  echo "  ██╔══╝  ██║╚██╗██║██║   ██║██║ ╚════██║██║     ██╔══██║██║╚██╗██║"
  echo "  ███████╗██║ ╚████║╚██████╔╝██║ ███████║╚██████╗██║  ██║██║ ╚████║"
  echo "  ╚══════╝╚═╝  ╚═══╝ ╚═════╝ ╚═╝ ╚══════╝ ╚═════╝╚═╝  ╚═╝╚═╝  ╚═══╝"
  echo -e "${NC}"
  echo -e "  ${CYAN}Multi-Target Enumeration Framework${NC}\n"
}

ok()      { echo -e "  ${GREEN}[✔]${NC} $1"; }
info()    { echo -e "  ${CYAN}[*]${NC} $1"; }
warn()    { echo -e "  ${YELLOW}[!]${NC} $1"; }
err()     { echo -e "  ${RED}[✘]${NC} $1"; }
section() { echo -e "\n${CYAN}${BOLD}━━━━ $1 ━━━━${NC}\n"; }

require() {
  command -v "$1" &>/dev/null || { warn "$1 not found – skipping related scans (run install_enum_tools.sh)"; return 1; }
}

usage() {
  echo -e "${BOLD}Usage:${NC}"
  echo "  $0 -t <target>           Single target (IP, CIDR, domain)"
  echo "  $0 -f <file>             File with targets (one per line)"
  echo "  $0 -t 10.0.0.1 -o /tmp  Custom output directory"
  echo ""
  echo -e "${BOLD}Module flags (combine freely):${NC}"
  echo "  --ports   Port scan only"
  echo "  --web     Web enumeration"
  echo "  --dns     DNS enumeration"
  echo "  --smb     SMB / Windows enumeration"
  echo "  --snmp    SNMP enumeration"
  echo "  --vuln    Vuln scanning (nmap scripts + nuclei)"
  echo "  --all     All modules (default)"
  echo ""
  echo -e "${BOLD}Options:${NC}"
  echo "  -w <wordlist>   Custom wordlist for dir brute-force"
  echo "  -T <threads>    Thread count (default: 50)"
  echo "  -h              This help"
  exit 0
}

# ── Argument Parsing ───────────────────────────────────────
CUSTOM_MODULES=false

while [[ $# -gt 0 ]]; do
  case $1 in
    -t) TARGETS+=("$2"); shift 2 ;;
    -f) TARGET_FILE="$2"; shift 2 ;;
    -o) OUTPUT_DIR="$2"; shift 2 ;;
    -w) WORDLIST="$2"; shift 2 ;;
    -T) THREADS="$2"; shift 2 ;;
    --ports) DO_PORTSCAN=true; DO_WEB=false; DO_DNS=false; DO_SMB=false; DO_SNMP=false; CUSTOM_MODULES=true; shift ;;
    --web)   DO_WEB=true; CUSTOM_MODULES=true; shift ;;
    --dns)   DO_DNS=true; CUSTOM_MODULES=true; shift ;;
    --smb)   DO_SMB=true; CUSTOM_MODULES=true; shift ;;
    --snmp)  DO_SNMP=true; CUSTOM_MODULES=true; shift ;;
    --vuln)  DO_VULN=true; CUSTOM_MODULES=true; shift ;;
    --all)   DO_PORTSCAN=true; DO_WEB=true; DO_DNS=true; DO_SMB=true; DO_SNMP=true; DO_VULN=true; shift ;;
    -h|--help) usage ;;
    *) err "Unknown argument: $1"; usage ;;
  esac
done

# Load targets from file
if [[ -n "$TARGET_FILE" ]]; then
  [[ -f "$TARGET_FILE" ]] || { err "File not found: $TARGET_FILE"; exit 1; }
  mapfile -t FILE_TARGETS < <(grep -v '^\s*#' "$TARGET_FILE" | grep -v '^\s*$')
  TARGETS+=("${FILE_TARGETS[@]}")
fi

[[ ${#TARGETS[@]} -eq 0 ]] && { err "No targets specified. Use -t or -f"; usage; }

# ── Output Setup ───────────────────────────────────────────
mkdir -p "$OUTPUT_DIR"
LOG="$OUTPUT_DIR/enum_scan.log"
exec > >(tee -a "$LOG") 2>&1

# ══════════════════════════════════════════════════════════
# MODULE FUNCTIONS
# ══════════════════════════════════════════════════════════

# ── 1. Port Scan ───────────────────────────────────────────
run_portscan() {
  local target="$1"
  local tdir="$2"
  section "PORT SCAN → $target"

  require nmap || return

  info "Quick TCP scan (top 1000 ports)..."
  nmap -sV -sC -T4 --open -oN "$tdir/nmap_quick.txt" "$target" 2>/dev/null
  ok "Quick scan saved: $tdir/nmap_quick.txt"

  info "Full TCP scan (all ports)..."
  nmap -sV -p- -T4 --open -oN "$tdir/nmap_full.txt" "$target" 2>/dev/null
  ok "Full scan saved: $tdir/nmap_full.txt"

  info "UDP scan (top 100 common UDP ports)..."
  nmap -sU --top-ports 100 -T4 -oN "$tdir/nmap_udp.txt" "$target" 2>/dev/null
  ok "UDP scan saved: $tdir/nmap_udp.txt"

  # Fast masscan if available
  if require masscan 2>/dev/null; then
    info "Masscan all ports (fast)..."
    masscan "$target" -p0-65535 --rate=10000 -oL "$tdir/masscan.txt" 2>/dev/null
    ok "Masscan saved: $tdir/masscan.txt"
  fi

  # Extract open ports for downstream use
  OPEN_PORTS=$(grep -oP '^\d+(?=/tcp\s+open)' "$tdir/nmap_full.txt" 2>/dev/null | paste -sd,)
  echo "$OPEN_PORTS" > "$tdir/open_ports.txt"
  info "Open ports: ${OPEN_PORTS:-none detected}"
}

# ── 2. Web Enumeration ─────────────────────────────────────
run_web() {
  local target="$1"
  local tdir="$2"
  section "WEB ENUMERATION → $target"

  # Determine if HTTP or HTTPS
  URLS=()
  curl -sk --max-time 5 "http://$target" -o /dev/null && URLS+=("http://$target")
  curl -sk --max-time 5 "https://$target" -o /dev/null && URLS+=("https://$target")
  [[ ${#URLS[@]} -eq 0 ]] && { warn "No HTTP/HTTPS service detected on $target"; return; }

  for URL in "${URLS[@]}"; do
    PROTO=$(echo "$URL" | cut -d: -f1)
    info "Target URL: $URL"

    # WhatWeb fingerprint
    if require whatweb 2>/dev/null; then
      info "WhatWeb fingerprint..."
      whatweb -a 3 "$URL" > "$tdir/whatweb_${PROTO}.txt" 2>/dev/null
      ok "WhatWeb: $tdir/whatweb_${PROTO}.txt"
    fi

    # Nikto
    if require nikto 2>/dev/null; then
      info "Nikto scan..."
      nikto -h "$URL" -o "$tdir/nikto_${PROTO}.txt" -Format txt 2>/dev/null
      ok "Nikto: $tdir/nikto_${PROTO}.txt"
    fi

    # Gobuster directory brute force
    if require gobuster 2>/dev/null; then
      info "Gobuster dir scan (wordlist: $WORDLIST)..."
      gobuster dir -u "$URL" -w "$WORDLIST" -t "$THREADS" \
        -o "$tdir/gobuster_dir_${PROTO}.txt" --no-error -q 2>/dev/null
      ok "Gobuster: $tdir/gobuster_dir_${PROTO}.txt"
    fi

    # FFUF fallback
    if ! command -v gobuster &>/dev/null && require ffuf 2>/dev/null; then
      info "FFUF dir scan..."
      ffuf -u "${URL}/FUZZ" -w "$WORDLIST" -t "$THREADS" \
        -o "$tdir/ffuf_${PROTO}.json" -of json -s 2>/dev/null
      ok "FFUF: $tdir/ffuf_${PROTO}.json"
    fi

    # WPScan for WordPress
    if require wpscan 2>/dev/null; then
      if curl -sk "$URL/wp-login.php" | grep -q "WordPress"; then
        info "WordPress detected – running WPScan..."
        wpscan --url "$URL" --enumerate ap,at,cb,dbe \
          -o "$tdir/wpscan_${PROTO}.txt" 2>/dev/null
        ok "WPScan: $tdir/wpscan_${PROTO}.txt"
      fi
    fi

    # SQLMap basic check on URL params
    if require sqlmap 2>/dev/null; then
      info "SQLMap basic crawl check..."
      sqlmap -u "$URL" --crawl=2 --batch --level=1 --risk=1 \
        --output-dir="$tdir/sqlmap" -q 2>/dev/null &
      ok "SQLMap running in background → $tdir/sqlmap/"
    fi
  done
}

# ── 3. DNS Enumeration ─────────────────────────────────────
run_dns() {
  local target="$1"
  local tdir="$2"
  section "DNS ENUMERATION → $target"

  # Only meaningful for domain names
  [[ "$target" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] && {
    warn "Target is an IP – skipping DNS zone enumeration"
  } || {
    if require dig 2>/dev/null; then
      info "DNS record lookup..."
      {
        echo "=== A Records ==="
        dig +short A "$target"
        echo -e "\n=== MX Records ==="
        dig +short MX "$target"
        echo -e "\n=== NS Records ==="
        dig +short NS "$target"
        echo -e "\n=== TXT Records ==="
        dig +short TXT "$target"
        echo -e "\n=== SOA Records ==="
        dig +short SOA "$target"
        echo -e "\n=== ANY Records ==="
        dig +short ANY "$target"
      } > "$tdir/dns_records.txt"
      ok "DNS records: $tdir/dns_records.txt"

      info "Zone transfer attempt..."
      NS=$(dig +short NS "$target" | head -1)
      [[ -n "$NS" ]] && dig axfr "$target" @"$NS" > "$tdir/dns_zonetransfer.txt" 2>/dev/null
      ok "Zone transfer: $tdir/dns_zonetransfer.txt"
    fi

    # Subfinder
    if require subfinder 2>/dev/null; then
      info "Subfinder subdomain discovery..."
      subfinder -d "$target" -o "$tdir/subdomains_subfinder.txt" -silent 2>/dev/null
      ok "Subfinder: $tdir/subdomains_subfinder.txt"
    fi

    # Sublist3r
    if [[ -f /opt/Sublist3r/sublist3r.py ]]; then
      info "Sublist3r subdomain scan..."
      python3 /opt/Sublist3r/sublist3r.py -d "$target" \
        -o "$tdir/subdomains_sublist3r.txt" 2>/dev/null
      ok "Sublist3r: $tdir/subdomains_sublist3r.txt"
    fi

    # theHarvester
    if require theHarvester 2>/dev/null; then
      info "theHarvester OSINT..."
      theHarvester -d "$target" -b all -f "$tdir/harvester_results" 2>/dev/null
      ok "theHarvester: $tdir/harvester_results.*"
    fi
  }

  # Reverse DNS
  if require dig 2>/dev/null; then
    info "Reverse DNS lookup..."
    dig +short -x "$target" > "$tdir/reverse_dns.txt" 2>/dev/null
    ok "Reverse DNS: $tdir/reverse_dns.txt"
  fi
}

# ── 4. SMB / Windows Enumeration ──────────────────────────
run_smb() {
  local target="$1"
  local tdir="$2"
  section "SMB / WINDOWS ENUMERATION → $target"

  if require enum4linux 2>/dev/null; then
    info "enum4linux full scan..."
    enum4linux -a "$target" > "$tdir/enum4linux.txt" 2>/dev/null
    ok "enum4linux: $tdir/enum4linux.txt"
  fi

  if [[ -f /opt/enum4linux-ng/enum4linux-ng.py ]]; then
    info "enum4linux-ng scan..."
    python3 /opt/enum4linux-ng/enum4linux-ng.py -A "$target" \
      -oJ "$tdir/enum4linux_ng" 2>/dev/null
    ok "enum4linux-ng JSON: $tdir/enum4linux_ng.json"
  fi

  if require smbclient 2>/dev/null; then
    info "SMB share listing (null session)..."
    smbclient -L "//$target" -N > "$tdir/smb_shares.txt" 2>/dev/null
    ok "SMB shares: $tdir/smb_shares.txt"
  fi

  if require nbtscan 2>/dev/null; then
    info "NetBIOS scan..."
    nbtscan "$target" > "$tdir/nbtscan.txt" 2>/dev/null
    ok "NBTscan: $tdir/nbtscan.txt"
  fi

  if require nmap 2>/dev/null; then
    info "Nmap SMB scripts..."
    nmap -p 445,139 --script smb-enum-shares,smb-enum-users,smb-os-discovery,smb-security-mode \
      -oN "$tdir/nmap_smb.txt" "$target" 2>/dev/null
    ok "Nmap SMB: $tdir/nmap_smb.txt"
  fi
}

# ── 5. SNMP Enumeration ────────────────────────────────────
run_snmp() {
  local target="$1"
  local tdir="$2"
  section "SNMP ENUMERATION → $target"

  if require onesixtyone 2>/dev/null; then
    info "onesixtyone community string brute force..."
    SNMP_STRINGS="/usr/share/seclists/Discovery/SNMP/common-snmp-community-strings.txt"
    [[ ! -f "$SNMP_STRINGS" ]] && SNMP_STRINGS="/usr/share/doc/onesixtyone/dict.txt"
    [[ -f "$SNMP_STRINGS" ]] && onesixtyone -c "$SNMP_STRINGS" "$target" > "$tdir/snmp_communities.txt" 2>/dev/null
    ok "SNMP communities: $tdir/snmp_communities.txt"
  fi

  if require snmpwalk 2>/dev/null; then
    info "SNMP walk (community: public)..."
    snmpwalk -v2c -c public "$target" > "$tdir/snmp_walk.txt" 2>/dev/null
    ok "SNMP walk: $tdir/snmp_walk.txt"
  fi

  if require nmap 2>/dev/null; then
    info "Nmap SNMP scripts..."
    nmap -sU -p 161 --script snmp-info,snmp-sysdescr,snmp-interfaces,snmp-processes \
      -oN "$tdir/nmap_snmp.txt" "$target" 2>/dev/null
    ok "Nmap SNMP: $tdir/nmap_snmp.txt"
  fi
}

# ── 6. Vuln Scan ──────────────────────────────────────────
run_vuln() {
  local target="$1"
  local tdir="$2"
  section "VULNERABILITY SCAN → $target"

  if require nmap 2>/dev/null; then
    info "Nmap vuln scripts..."
    nmap -sV --script vuln -oN "$tdir/nmap_vuln.txt" "$target" 2>/dev/null
    ok "Nmap vuln: $tdir/nmap_vuln.txt"
  fi

  if require nuclei 2>/dev/null; then
    info "Nuclei template scan..."
    nuclei -u "http://$target" -o "$tdir/nuclei.txt" -silent 2>/dev/null
    ok "Nuclei: $tdir/nuclei.txt"
  fi
}

# ── Summary Report ─────────────────────────────────────────
generate_report() {
  REPORT="$OUTPUT_DIR/SUMMARY_REPORT.txt"
  {
    echo "============================================================"
    echo "  ENUMERATION SUMMARY REPORT"
    echo "  Generated: $(date)"
    echo "  Targets:   ${TARGETS[*]}"
    echo "============================================================"
    echo ""
    for t in "${TARGETS[@]}"; do
      echo "── TARGET: $t ──────────────────────────────────────"
      TDIR="$OUTPUT_DIR/$(echo "$t" | tr '/' '_')"
      [[ -f "$TDIR/open_ports.txt" ]] && echo "  Open Ports : $(cat "$TDIR/open_ports.txt")"
      [[ -f "$TDIR/subdomains_subfinder.txt" ]] && {
        COUNT=$(wc -l < "$TDIR/subdomains_subfinder.txt")
        echo "  Subdomains : $COUNT found"
      }
      [[ -f "$TDIR/smb_shares.txt" ]] && grep -q "Sharename" "$TDIR/smb_shares.txt" && echo "  SMB Shares : FOUND (see smb_shares.txt)"
      [[ -f "$TDIR/snmp_walk.txt" ]] && [[ -s "$TDIR/snmp_walk.txt" ]] && echo "  SNMP       : Community 'public' responded"
      [[ -f "$TDIR/nmap_vuln.txt" ]] && grep -q "VULNERABLE" "$TDIR/nmap_vuln.txt" && echo "  Vulns      : VULNERABILITIES FOUND (see nmap_vuln.txt)"
      echo ""
    done
    echo "  Full results in: $OUTPUT_DIR"
    echo "============================================================"
  } > "$REPORT"
  cat "$REPORT"
}

# ══════════════════════════════════════════════════════════
# MAIN LOOP
# ══════════════════════════════════════════════════════════
clear
banner
echo -e "  ${GREEN}Targets (${#TARGETS[@]}):${NC} ${TARGETS[*]}"
echo -e "  ${GREEN}Output:${NC}           $OUTPUT_DIR"
echo -e "  ${GREEN}Wordlist:${NC}         $WORDLIST"
echo -e "  ${GREEN}Threads:${NC}          $THREADS"
echo ""

for TARGET in "${TARGETS[@]}"; do
  TDIR="$OUTPUT_DIR/$(echo "$TARGET" | tr '/' '_')"
  mkdir -p "$TDIR"

  echo -e "\n${MAGENTA}${BOLD}╔══════════════════════════════════════╗${NC}"
  echo -e "${MAGENTA}${BOLD}║  TARGET: $TARGET${NC}"
  echo -e "${MAGENTA}${BOLD}╚══════════════════════════════════════╝${NC}"

  $DO_PORTSCAN && run_portscan "$TARGET" "$TDIR"
  $DO_DNS      && run_dns      "$TARGET" "$TDIR"
  $DO_WEB      && run_web      "$TARGET" "$TDIR"
  $DO_SMB      && run_smb      "$TARGET" "$TDIR"
  $DO_SNMP     && run_snmp     "$TARGET" "$TDIR"
  $DO_VULN     && run_vuln     "$TARGET" "$TDIR"

  ok "Done with $TARGET → results at $TDIR"
done

generate_report
echo -e "\n  ${GREEN}${BOLD}All scans complete!${NC} Full log: $LOG\n"