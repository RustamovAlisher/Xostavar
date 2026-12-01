#!/usr/bin/env bash
# Variantga o'tishda qoldiq/tarix noto'g'ri variantga ketgan bo'lsa — to'g'ri variantga ko'chirish (bir martalik).
# Ishlatish (backend/deploy ichida):
#   ./oneoff/fix-variant-swap.sh prod|demo <MAHSULOT_SKU> <NOTO'G'RI_VARIANT_SKU> <TO'G'RI_VARIANT_SKU>
# Oldin avtomatik zaxira olinadi. Tekshiruvdan o'tmasa baza o'zgarmaydi.
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-}" in
  prod) ENV_FILE=.env.prod; PROJECT=xostavar ;;
  demo) ENV_FILE=.env.demo; PROJECT=xostavar-demo ;;
  *) echo "Ishlatish: $0 prod|demo PRODUCT_SKU FROM_VARIANT_SKU TO_VARIANT_SKU"; exit 1 ;;
esac
[ $# -eq 4 ] || { echo "4 ta argument kerak"; exit 1; }
DC=(docker compose -p "$PROJECT" --env-file "$ENV_FILE" -f docker-compose.prod.yml)
mkdir -p backups
"${DC[@]}" exec -T postgres sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc' > "backups/$PROJECT-pre-fix-$(date +%Y%m%d-%H%M).dump"
echo "zaxira olindi"
"${DC[@]}" exec -T postgres sh -c "psql -U \"\$POSTGRES_USER\" -d \"\$POSTGRES_DB\" -v product_sku='$2' -v from_sku='$3' -v to_sku='$4' -f -" < oneoff/fix-variant-swap.sql
