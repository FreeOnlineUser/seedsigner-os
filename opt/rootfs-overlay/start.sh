#!/bin/sh

# Wait for devices to be ready
sleep 2

# Mount boot partition for logging (FAT partition readable from Windows)
mkdir -p /boot
mount -t vfat /dev/mmcblk0p1 /boot

# Write mount debug info
echo "=== Mount Debug ===" > /boot/mount_debug.log 2>&1
echo "Date: $(date)" >> /boot/mount_debug.log 2>&1
mount >> /boot/mount_debug.log 2>&1
ls -la /dev/mmcblk* >> /boot/mount_debug.log 2>&1
sync

cd /opt/src/

# Debug version - writes output to FAT boot partition
/usr/bin/python3 main.py >> /boot/seedsigner.log 2>&1 &
