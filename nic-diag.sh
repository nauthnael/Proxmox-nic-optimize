#!/usr/bin/env bash
# nic-diag.sh - Network card diagnostic report for Proxmox NIC optimization.
# Usage: sudo bash nic-diag.sh [interface]

set -u

IFACE="${1:-}"
HOSTNAME="$(hostname)"

need_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "WARN: command not found: $1"
        return 1
    fi
}

section() {
    echo ""
    echo "### $1 ###"
}

# Auto-detect primary interface if not specified.
if [[ -z "$IFACE" ]]; then
    IFACE="$(ip route get 1.1.1.1 2>/dev/null | grep -oP 'dev \K\S+' | head -1 || true)"
    [[ -z "$IFACE" ]] && IFACE="$(ls /sys/class/net/ 2>/dev/null | grep -v '^lo$' | head -1 || true)"
fi

if [[ -z "$IFACE" || ! -d "/sys/class/net/$IFACE" ]]; then
    echo "ERROR: interface not found."
    echo "Usage: sudo bash nic-diag.sh [interface]"
    echo ""
    echo "Available interfaces:"
    ls /sys/class/net/ 2>/dev/null || true
    exit 1
fi

echo "=================================================="
echo " NIC DIAGNOSTIC REPORT"
echo " Host: $HOSTNAME | Interface: $IFACE"
echo " Date: $(date)"
echo "=================================================="

section "1. DRIVER & HARDWARE INFO"
need_cmd ethtool && ethtool -i "$IFACE" 2>&1

section "2. QUEUE COUNT"
need_cmd ethtool && ethtool -l "$IFACE" 2>&1
echo "--- sysfs queues ---"
ls "/sys/class/net/$IFACE/queues/" 2>&1
echo "RX queues: $(ls "/sys/class/net/$IFACE/queues/" 2>/dev/null | grep -c '^rx')"
echo "TX queues: $(ls "/sys/class/net/$IFACE/queues/" 2>/dev/null | grep -c '^tx')"

section "3. OFFLOAD FEATURES"
need_cmd ethtool && ethtool -k "$IFACE" 2>&1 | grep -E "checksum|scatter|segmentation|offload|hashing|gro|gso|lro|rss|rps" || true

section "4. LINK SPEED & SETTINGS"
need_cmd ethtool && ethtool "$IFACE" 2>&1 | grep -E "Speed|Duplex|Auto|Link|Port|Transceiver" || true

section "5. IRQ DISTRIBUTION"
echo "--- Interrupts for $IFACE ---"
grep "$IFACE" /proc/interrupts 2>&1 || true
echo ""
echo "--- All NIC-related IRQs ---"
grep -E "eth|nic|enp|ens|eno|bond|mlx|ixgbe|i40e|igb|virtio" /proc/interrupts 2>&1 || true

section "6. CURRENT RPS/RFS CONFIG"
for f in /sys/class/net/"$IFACE"/queues/rx-*/rps_cpus; do
    [[ -e "$f" ]] && echo "  $f = $(cat "$f")"
done
for f in /sys/class/net/"$IFACE"/queues/rx-*/rps_flow_cnt; do
    [[ -e "$f" ]] && echo "  $f = $(cat "$f")"
done
echo "  rps_sock_flow_entries = $(cat /proc/sys/net/core/rps_sock_flow_entries 2>/dev/null || echo unavailable)"

section "7. CPU TOPOLOGY"
echo "Physical cores: $(grep -c ^processor /proc/cpuinfo 2>/dev/null || echo unavailable)"
echo "NUMA nodes: $(ls /sys/devices/system/node/ 2>/dev/null | grep -c '^node' || echo unavailable)"
echo "CPU model: $(grep 'model name' /proc/cpuinfo 2>/dev/null | head -1 | cut -d: -f2 | xargs || echo unavailable)"
lscpu 2>/dev/null | grep -E "Socket|Core|Thread|NUMA" || true

section "8. NET_RX SOFTIRQ PER CPU (snapshot)"
grep NET_RX /proc/softirqs 2>&1 || true

section "9. PCI DEVICE INFO"
if command -v lspci >/dev/null 2>&1; then
    PCI_ADDR="$(ethtool -i "$IFACE" 2>/dev/null | awk '/bus-info/ {print $2}')"
    if [[ -n "$PCI_ADDR" ]]; then
        echo "PCI address: $PCI_ADDR"
        lspci -v -s "$PCI_ADDR" 2>&1 | head -30
    else
        echo "No PCI address found (virtual NIC?)"
        lspci | grep -iE "ethernet|network" 2>&1 || true
    fi
else
    echo "lspci not available"
fi

section "10. CONNTRACK STATS"
echo "  nf_conntrack_count = $(cat /proc/sys/net/netfilter/nf_conntrack_count 2>/dev/null || echo unavailable)"
echo "  nf_conntrack_max   = $(cat /proc/sys/net/netfilter/nf_conntrack_max 2>/dev/null || echo unavailable)"
if command -v conntrack >/dev/null 2>&1; then
    conntrack -S 2>/dev/null | awk '{
        found+=$2; invalid+=$4; drop+=$10; error+=$14
    } END {
        printf "  Total: found=%d invalid=%d drop=%d error=%d\n", found, invalid, drop, error
    }'
else
    echo "  conntrack command not available"
fi

section "11. NETWORK STATS"
ip -s link show "$IFACE" 2>&1
echo ""
need_cmd ethtool && ethtool -S "$IFACE" 2>&1 | head -40

section "12. CURRENT SYSCTL NET SETTINGS"
sysctl net.core.netdev_max_backlog \
       net.core.rmem_max \
       net.core.wmem_max \
       net.core.rmem_default \
       net.core.wmem_default \
       net.ipv4.tcp_rmem \
       net.ipv4.tcp_wmem \
       net.core.somaxconn \
       net.ipv4.tcp_max_syn_backlog 2>/dev/null

echo ""
echo "=================================================="
echo " END OF REPORT - Host: $HOSTNAME"
echo "=================================================="
