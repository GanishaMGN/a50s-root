MISC=/dev/block/by-name/misc
PARAM=/dev/block/by-name/param

echo ==PARAM_HEX==
dd if=$PARAM bs=64 count=8 2>/dev/null | od -A d -t x1 | head -12
echo ==PARAM_TEXT==
dd if=$PARAM bs=4096 count=8 2>/dev/null | strings | head -30
echo

echo ==ARM_BCB==
dd if=/dev/zero of=$MISC bs=2048 count=1 conv=notrunc 2>/dev/null
printf 'boot-recovery' | dd of=$MISC bs=1 count=13 conv=notrunc 2>/dev/null
sync
echo "misc sekarang:"
dd if=$MISC bs=1 count=32 2>/dev/null | od -A d -t c | head -3
