# Persistent XFS storage on RHEL

Build a dedicated /data filesystem on a second VMware virtual disk. Use fdisk to create a partition and its filesystem UUID to mount it at boot. The final check compares the live mount with /etc/fstab and verifies a file written before reboot.

## 1. Identify the new disk

Use a RHEL 9 lab VM with sudo access. Run the following before adding storage, then power down, attach a new empty virtual disk (2 GiB is sufficient), boot and compare the output.

```bash
lsblk -o NAME,PATH,SIZE,TYPE,FSTYPE,MOUNTPOINTS,MODEL
```

Set DISK to the newly added whole disk. The path below is an example. Confirm its size and check that it has no partitions, filesystem signatures or mount points. Leave the OS disk and any existing data disks alone.

```bash
DISK=/dev/sdb
lsblk -o PATH,SIZE,TYPE,FSTYPE,MOUNTPOINTS "$DISK"
sudo wipefs --no-act "$DISK"
```

## 2. Partition and format

Run **sudo fdisk "$DISK"** interactively. On the confirmed empty disk, enter **g** for GPT, **n** for a new partition and accept the defaults for number, first sector and last sector. Enter **p** to review the proposed table. Use **w** to write it or **q** to quit without saving.

```bash
sudo udevadm settle
lsblk -o PATH,SIZE,TYPE,FSTYPE,MOUNTPOINTS "$DISK"
```

Set PART to the new row marked **part**. SATA and NVMe partition names differ. Formatting writes a new filesystem. Use only the new partition you just created.

```bash
PART=/dev/sdb1
sudo mkfs.xfs "$PART"
sudo blkid "$PART"
```

## 3. Configure the mount

Use /data only if it is unused and empty. Back up fstab and print the exact line for this filesystem.

```bash
sudo mkdir -p /data
ls -la /data
findmnt --mountpoint /data
sudo cp -a /etc/fstab "/etc/fstab.backup.$(date +%Y%m%d-%H%M%S)"
UUID=$(sudo blkid -s UUID -o value "$PART")
printf 'UUID=%s /data xfs defaults 0 0\n' "$UUID"
sudoedit /etc/fstab
```

Add the printed line once. If /data already has an entry, resolve that conflict first. Run the following commands one at a time. Correct any verification or mount error before continuing.

```bash
sudo systemctl daemon-reload
sudo findmnt --verify --verbose
sudo mount /data
findmnt --mountpoint /data -o TARGET,SOURCE,FSTYPE,UUID
```

## 4. Verify persistence

Confirm the displayed UUID matches your partition. Save the current boot ID on the mounted disk. Run the next command **only before reboot**.

```bash
mountpoint -q /data && sudo cp /proc/sys/kernel/random/boot_id /data/.storage-lab-boot-id
sudo reboot
```

After reboot, return to this repository and run:

```bash
sudo bash scripts/verify-storage.sh
```

The check requires an exact /data mount, XFS, a matching UUID entry in fstab and a marker from an earlier boot. Save the output or a screenshot from your own run as project evidence.

## Troubleshooting

- **Partition missing:** check the selected disk with lsblk. A SATA partition can look like /dev/sdb1 while NVMe can look like /dev/nvme0n2p1.
- **Mount fails:** compare blkid with the UUID in fstab and check the filesystem type. Validate fstab again before rebooting.
- **Marker has the current boot ID:** reboot after writing it. Rewriting it after reboot restarts the test.
