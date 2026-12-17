#!/usr/bin/env bash
set -euo pipefail

SOURCE_DIR=""
TARGET_DIR=""
BACKUP_DIR=""
FSTAB_LINE="${TARGET_DIR} ${SOURCE_DIR} none bind 0 0"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Execute este script como root (ex.: sudo bash $0)" >&2
  exit 1
fi

if [[ ! -d "${SOURCE_DIR}" ]]; then
  echo "Diretório de origem '${SOURCE_DIR}' não encontrado." >&2
  exit 1
fi

if mountpoint -q "${SOURCE_DIR}"; then
  echo "'${SOURCE_DIR}' já é um ponto de montagem ativo." >&2
  exit 1
fi

# Garante que a partição ou pasta base do destino exista e esteja montada
TARGET_PARENT="$(dirname "${TARGET_DIR}")"
if [[ ! -d "${TARGET_PARENT}" ]]; then
  echo "Diretório pai '${TARGET_PARENT}' não existe. Verifique se a partição está montada." >&2
  exit 1
fi

echo "1/5 Parando serviço auxiliar do Flatpak..."
systemctl stop flatpak-system-helper.service 2>/dev/null || true

echo "2/5 Criando diretório de destino '${TARGET_DIR}'..."
mkdir -p "${TARGET_DIR}"

echo "3/5 Copiando dados preservando permissões, atributos e hard links..."
rsync -aHAX --info=progress2 "${SOURCE_DIR}/" "${TARGET_DIR}/"

echo "4/5 Movendo '${SOURCE_DIR}' para backup em '${BACKUP_DIR}' e recriando ponto de montagem..."
mv "${SOURCE_DIR}" "${BACKUP_DIR}"
mkdir -p "${SOURCE_DIR}"

echo "5/5 Configurando /etc/fstab e ativando bind mount..."
if ! grep -Fqx "${FSTAB_LINE}" /etc/fstab; then
  printf '%s\n' "${FSTAB_LINE}" >> /etc/fstab
fi

systemctl daemon-reload
mount "${SOURCE_DIR}"

echo ""
echo "Migração concluída com sucesso!"
echo "Verificação de montagem:"
findmnt "${SOURCE_DIR}"
echo ""
echo "Teste alguns apps Flatpak e rode 'flatpak list'."
echo "Quando tiver certeza de que está tudo OK, remova o backup com:"
echo "  sudo rm -rf '${BACKUP_DIR}'"