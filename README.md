# Proxmox NIC Optimize

Script chan doan card mang cho may chu Proxmox, phuc vu viec toi uu NIC khi chay nhieu CT/node ARO. Script thu thap thong tin driver, queue, offload, IRQ, RPS/RFS, CPU topology, softirq, PCI, conntrack, network stats va sysctl net settings.

Muc tieu hien tai cua repo la tao report theo tung may Proxmox. Sau do ban co the gui report cho AI de de xuat lenh toi uu phu hop voi tung cau hinh CPU va card mang.

## Chay nhanh tren Proxmox

Tu may Proxmox, chay lenh sau de tai script va tao report cho interface chinh:

```bash
curl -fsSL https://raw.githubusercontent.com/nauthnael/Proxmox-nic-optimize/main/nic-diag.sh -o nic-diag.sh
chmod +x nic-diag.sh
sudo ./nic-diag.sh | tee "nic-report-$(hostname)-$(date +%F).txt"
```

Neu muon chi dinh interface cu the, vi du `vmbr0`, `eno1`, `enp1s0f0`:

```bash
sudo ./nic-diag.sh vmbr0 | tee "nic-report-$(hostname)-vmbr0-$(date +%F).txt"
```

## Chay truc tiep khong luu script

Sau khi repo da duoc tao tren GitHub, co the chay mot dong:

```bash
curl -fsSL https://raw.githubusercontent.com/nauthnael/Proxmox-nic-optimize/main/nic-diag.sh | sudo bash -s -- | tee "nic-report-$(hostname)-$(date +%F).txt"
```

Chi dinh interface khi chay truc tiep:

```bash
curl -fsSL https://raw.githubusercontent.com/nauthnael/Proxmox-nic-optimize/main/nic-diag.sh | sudo bash -s -- vmbr0 | tee "nic-report-$(hostname)-vmbr0-$(date +%F).txt"
```

## Goi y cai cong cu phu tro

Tren Proxmox/Debian, mot so thong tin se day du hon neu co `ethtool`, `pciutils`, `conntrack`:

```bash
apt update
apt install -y ethtool pciutils conntrack
```

## Gui report cho AI

Sau khi chay script, gui file `nic-report-*.txt` kem boi canh:

- May dang chay bao nhieu CT/node ARO.
- NIC nao dang gan voi bridge chinh.
- Luu luong chu yeu la public, private, VXLAN, proxy, RPC hay mixed.
- Muc tieu uu tien: throughput, latency, giam packet drop, hay can bang CPU.

Vi cac may Proxmox co CPU, NUMA, driver va NIC khac nhau, khong nen copy nguyen lenh toi uu tu may nay sang may khac neu chua xem report.

## Noi dung report

Script thu thap:

- Driver va hardware NIC.
- So RX/TX queue.
- Offload features.
- Link speed va duplex.
- IRQ distribution.
- RPS/RFS config hien tai.
- CPU topology va NUMA.
- NET_RX softirq snapshot.
- PCI device info.
- Conntrack stats.
- Network stats.
- Sysctl network settings.

## Luu y

Script nay chi doc thong tin he thong va in report, khong thay doi cau hinh Proxmox. Mot so muc can quyen `root` de doc day du, vi vay nen chay bang `sudo`.
