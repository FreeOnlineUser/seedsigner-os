#!/bin/sh

# Fill screen with blue to show script is running
dd if=/dev/zero bs=1024 count=600 2>/dev/null | tr '\0' '\377' > /dev/fb0 2>/dev/null

# Mount boot partition for settings persistence
mkdir -p /mnt/microsd
mount -t vfat /dev/mmcblk0p1 /mnt/microsd

cd /opt/src/

# Run Python and capture any errors
/usr/bin/python3 main.py 2>&1 &
