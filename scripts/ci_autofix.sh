#!/usr/bin/env bash
# ci_autofix.sh — idempotent pre-build auto-fixes for known c2s kernel issues.
# Safe to run repeatedly: every fix is a no-op (with a log line) when the
# tree is already fixed. Run from the kernel tree root before building.
set -u
log() { echo "[ci_autofix] $*"; }
FIXED=0

# --- Fix 1: KSU_SUSFS Kconfig definitions ---------------------------------
# Root cause found 2026-12-14: SUSFS code exists in-tree but no Kconfig
# defined CONFIG_KSU_SUSFS*, so olddefconfig dropped them silently and
# susfs.o never built (BRENE: "SUSFS operation not supported").
if grep -q '^config KSU_SUSFS$' fs/Kconfig; then
  log "OK: KSU_SUSFS Kconfig block already present in fs/Kconfig"
else
  log "FIX: appending KSU_SUSFS Kconfig block to fs/Kconfig"
  cat >> fs/Kconfig <<'KCONFIG_EOF'

config KSU_SUSFS
	bool "KernelSU addon - SUSFS"
	depends on KSU
	default y
	help
	  SUSFS non-GKI root-hiding addon for KernelSU.

config KSU_SUSFS_SUS_PATH
	bool "Enable to hide suspicious path"
	depends on KSU_SUSFS
	default y

config KSU_SUSFS_SUS_MOUNT
	bool "Enable to hide suspicious mount"
	depends on KSU_SUSFS
	default y

config KSU_SUSFS_SUS_KSTAT
	bool "Enable to spoof kstat"
	depends on KSU_SUSFS
	default y

config KSU_SUSFS_TRY_UMOUNT
	bool "Enable to try umount"
	depends on KSU_SUSFS
	default y

config KSU_SUSFS_SPOOF_UNAME
	bool "Enable to spoof uname"
	depends on KSU_SUSFS
	default y

config KSU_SUSFS_ENABLE_LOG
	bool "Enable SUSFS log"
	depends on KSU_SUSFS
	default n

config KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS
	bool "Enable to hide KSU and SUSFS symbols"
	depends on KSU_SUSFS
	default y

config KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG
	bool "Enable to spoof cmdline or bootconfig"
	depends on KSU_SUSFS
	default y

config KSU_SUSFS_OPEN_REDIRECT
	bool "Enable open redirect"
	depends on KSU_SUSFS
	default y

config KSU_SUSFS_SUS_MAP
	bool "Enable to hide suspicious map"
	depends on KSU_SUSFS
	default y
KCONFIG_EOF
  FIXED=1
fi

# --- Fix 2: fanotify_fdinfo signature for SUSFS sus_mount ------------------
# SUSFS patch changed show_fdinfo() callback to take struct file* and fixed
# inotify_fdinfo but not fanotify_fdinfo -> compile error when SUSFS on.
FD=fs/notify/fdinfo.c
if [ -f "$FD" ]; then
  if grep -q 'fanotify_fdinfo(struct seq_file \*m, struct fsnotify_mark \*mark, struct file \*file)' "$FD"; then
    log "OK: fanotify_fdinfo SUSFS signature already present"
  elif grep -q '^static void fanotify_fdinfo(struct seq_file \*m, struct fsnotify_mark \*mark)$' "$FD"; then
    log "FIX: adding SUSFS file* param to fanotify_fdinfo in $FD"
    perl -0pi -e 's/^static void fanotify_fdinfo\(struct seq_file \*m, struct fsnotify_mark \*mark\)$/#ifdef CONFIG_KSU_SUSFS_SUS_MOUNT\nstatic void fanotify_fdinfo(struct seq_file *m, struct fsnotify_mark *mark, struct file *file)\n#else\nstatic void fanotify_fdinfo(struct seq_file *m, struct fsnotify_mark *mark)\n#endif/m' "$FD"
    grep -q 'fanotify_fdinfo(struct seq_file \*m, struct fsnotify_mark \*mark, struct file \*file)' "$FD" \
      && log "FIX applied: fanotify_fdinfo signature" \
      || { log "ERROR: fanotify fix did not apply"; exit 1; }
    FIXED=1
  else
    log "WARN: fanotify_fdinfo pattern not found in $FD (upstream changed?) — leaving as-is"
  fi
fi

# --- Fix 3: verify defconfig SUSFS symbols --------------------------------
DEF=arch/arm64/configs/exynos9830_defconfig
MISSING=0
for sym in CONFIG_KSU CONFIG_KSU_SUSFS CONFIG_KSU_SUSFS_SUS_PATH \
           CONFIG_KSU_SUSFS_SUS_MOUNT CONFIG_KSU_SUSFS_SUS_KSTAT \
           CONFIG_KSU_SUSFS_SPOOF_UNAME CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS \
           CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG CONFIG_KSU_SUSFS_OPEN_REDIRECT; do
  if grep -q "^${sym}=y" "$DEF"; then
    log "OK: $sym=y in defconfig"
  else
    log "FIX: appending $sym=y to defconfig"
    echo "${sym}=y" >> "$DEF"
    MISSING=1; FIXED=1
  fi
done
# SUSFS log must stay OFF in production (leak + spam).
if grep -q '^CONFIG_KSU_SUSFS_ENABLE_LOG=y' "$DEF"; then
  log "FIX: disabling CONFIG_KSU_SUSFS_ENABLE_LOG in defconfig"
  sed -i 's/^CONFIG_KSU_SUSFS_ENABLE_LOG=y/# CONFIG_KSU_SUSFS_ENABLE_LOG is not set/' "$DEF"
  FIXED=1
else
  log "OK: SUSFS log off in defconfig"
fi

if [ "$FIXED" = 1 ]; then
  log "auto-fixes applied (see lines above)"
else
  log "tree already clean — no fixes needed"
fi
exit 0
