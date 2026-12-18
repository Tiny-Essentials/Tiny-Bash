#!/usr/bin/env bash
set -euo pipefail

SOURCE_DIR="/var/lib/flatpak"
TARGET_DIR=""
BACKUP_DIR="/var/lib/flatpak.bak"

usage() {
  cat >&2 <<EOF
Usage: sudo bash $0 -t <target_dir> [-s <source_dir>] [-b <backup_dir>]

Options:
  -s <source_dir>  Source directory (default: /var/lib/flatpak)
  -t <target_dir>  Target directory (required, no default)
  -b <backup_dir>  Backup directory (default: /var/lib/flatpak.bak)
  -h               Show this help message
EOF
}

while getopts ":s:t:b:h" opt; do
  case "${opt}" in
    s) SOURCE_DIR="${OPTARG}" ;;
    t) TARGET_DIR="${OPTARG}" ;;
    b) BACKUP_DIR="${OPTARG}" ;;
    h)
      usage
      exit 0
      ;;
    \?)
      echo "Invalid option: -${OPTARG}" >&2
      usage
      exit 1
      ;;
    :)
      echo "Option -${OPTARG} requires an argument." >&2
      usage
      exit 1
      ;;
  esac
done

if [[ -z "${TARGET_DIR}" ]]; then
  echo "Target directory (-t) is empty. Refusing to continue." >&2
  usage
  exit 1
fi

FSTAB_LINE="${TARGET_DIR} ${SOURCE_DIR} none bind 0 0"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this script as root (e.g., sudo bash $0 -t <target_dir>)" >&2
  exit 1
fi

if [[ ! -d "${SOURCE_DIR}" ]]; then
  echo "Source directory '${SOURCE_DIR}' not found." >&2
  exit 1
fi

if mountpoint -q "${SOURCE_DIR}"; then
  echo "'${SOURCE_DIR}' is already an active mount point." >&2
  exit 1
fi

# Ensure the partition or parent directory of the target exists and is mounted
TARGET_PARENT="$(dirname "${TARGET_DIR}")"
if [[ ! -d "${TARGET_PARENT}" ]]; then
  echo "Parent directory '${TARGET_PARENT}' does not exist. Check whether the partition is mounted." >&2
  exit 1
fi

echo "1/5 Stopping Flatpak helper service..."
systemctl stop flatpak-system-helper.service 2>/dev/null || true

echo "2/5 Creating target directory '${TARGET_DIR}'..."
mkdir -p "${TARGET_DIR}"

echo "3/5 Copying data while preserving permissions, attributes, and hard links..."
rsync -aHAX --info=progress2 "${SOURCE_DIR}/" "${TARGET_DIR}/"

echo "4/5 Moving '${SOURCE_DIR}' to backup at '${BACKUP_DIR}' and recreating mount point..."
mv "${SOURCE_DIR}" "${BACKUP_DIR}"
mkdir -p "${SOURCE_DIR}"

echo "5/5 Configuring /etc/fstab and activating bind mount..."
if ! grep -Fqx "${FSTAB_LINE}" /etc/fstab; then
  printf '%s\n' "${FSTAB_LINE}" >> /etc/fstab
fi

systemctl daemon-reload
mount "${SOURCE_DIR}"

echo ""
echo "Migration completed successfully!"
echo "Mount check:"
findmnt "${SOURCE_DIR}"
echo ""
echo "Test a few Flatpak apps and run 'flatpak list'."
echo "Once you are sure everything is OK, remove the backup with:"
echo "  sudo rm -rf '${BACKUP_DIR}'"