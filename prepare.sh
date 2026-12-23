#!/usr/bin/env bash
# Один раз сохраняет имя каталога и ID публичного образа. Облачные ресурсы не меняет.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
config=bookstore.auto.tfvars.json
folder_id=$(yc config get folder-id)
[[ -n $folder_id ]] || { echo 'Сначала выполните yc init.' >&2; exit 1; }
folder=$(yc resource-manager folder get --id "$folder_id" --format json |
    jq -er '.name | select(type == "string" and length > 0)')
if [[ -f $config ]]; then
    jq -e --arg folder "$folder" \
        '.folder_name == $folder and (.coi_image_id | type == "string" and length > 0)' "$config" >/dev/null ||
        { echo 'Каталог изменился или файл параметров повреждён. Проверьте профиль и состояние Terraform.' >&2; exit 1; }
    printf 'Использую прежние параметры для каталога %s.\n' "$folder"
    exit 0
fi
image=$(yc compute image get-latest-from-family container-optimized-image \
    --folder-id standard-images --format json | jq -er '.id | select(type == "string" and length > 0)')
# Не перезаписываем уже выбранный образ при повторном запуске.
set -C
jq -n --arg name "$folder" --arg image "$image" \
    '{folder_name: $name, coi_image_id: $image}' > "$config"
printf 'Каталог — %s. Образ COI — %s. Параметры записаны в %s.\n' "$folder" "$image" "$config"
