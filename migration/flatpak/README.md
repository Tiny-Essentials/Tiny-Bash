# Flatpak Directory Migration Script

A Bash script to migrate a Flatpak directory (defaulting to `/var/lib/flatpak`) to another partition or drive, back up the original directory, and keep the original path working via a persistent bind mount in `/etc/fstab`.

## Requirements

- Linux with `bash`, `rsync`, `mount`, `findmnt`, `mountpoint`, and `systemd`
- Root privileges (`sudo`)
- Target partition or parent directory already mounted

## Options

| Flag | Description | Default |
| --- | --- | --- |
| `-t <target_dir>` | Target directory for the migrated data (required) | *(empty; script refuses to run)* |
| `-s <source_dir>` | Source directory to migrate | `/var/lib/flatpak` |
| `-b <backup_dir>` | Backup location for the original directory | `/var/lib/flatpak.bak` |
| `-h` | Display usage help and exit | N/A |

## Usage

Make the script executable (optional):

```bash
chmod +x migrate-flatpak.sh
