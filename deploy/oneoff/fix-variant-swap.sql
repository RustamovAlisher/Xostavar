-- Bir martalik tuzatish: variantsiz → variantli o'tishda qoldiq va tarix NOTO'G'RI variantga o'tkazilgan.
-- Hammasini (qoldiq, kirim qatorlari, jurnal, sotuv qatorlari) to'g'ri variantga ko'chiradi.
-- Ishlatish:
--   psql "$DATABASE_URL" -v product_sku='SETKA-DAROJNI-15' -v from_sku='SETKA-DAROJNI-15-3-5-SIM-QALIN' -v to_sku='SETKA-DAROJNI-15-3-1-M' -f fix-variant-swap.sql
-- Xavfsizlik: noto'g'ri variantda o'tishdan KEYIN harakat (kirim/sotuv) bo'lsa yoki to'g'ri variantda qoldiq bo'lsa — hech narsa o'zgarmaydi.
\set ON_ERROR_STOP on
select set_config('fix.p', :'product_sku', false), set_config('fix.from', :'from_sku', false), set_config('fix.to', :'to_sku', false);
begin;
do $$
declare
  p uuid; v_bad uuid; v_ok uuid; ok_name text; t_conv timestamptz; n int;
begin
  select id into p from products where lower(sku) = lower(current_setting('fix.p')) and deleted_at is null;
  select id into v_bad from product_variants where product_id = p and lower(sku) = lower(current_setting('fix.from')) and deleted_at is null;
  select id, name into v_ok, ok_name from product_variants where product_id = p and lower(sku) = lower(current_setting('fix.to')) and deleted_at is null;
  if p is null or v_bad is null or v_ok is null then raise exception 'Mahsulot yoki variant SKU topilmadi'; end if;

  select max(ts) into t_conv from audit_logs where target_id = p::text and details like '%variantiga o''tkazildi%';
  if t_conv is null then raise exception 'Variantga o''tkazish yozuvi (audit) topilmadi'; end if;
  select count(*) into n from stock_movements where variant_id = v_bad and created_at > t_conv;
  if n > 0 then raise exception 'Noto''g''ri variantda o''tishdan keyin % ta harakat bor — avval ularni bekor qiling', n; end if;
  select count(*) into n from stock_movements where variant_id = v_ok;
  if n > 0 then raise exception 'To''g''ri variantda allaqachon % ta harakat bor', n; end if;
  if exists (select 1 from stock_levels where variant_id = v_ok and stock <> 0) then raise exception 'To''g''ri variantda qoldiq bor'; end if;

  -- Qoldiq qatori: to'g'ri variantning bo'sh qatori bo'lsa (min qoldiq saqlanadi) — qoldiq unga qo'shiladi
  update stock_levels ok set stock = bad.stock from stock_levels bad
    where ok.variant_id = v_ok and bad.variant_id = v_bad and bad.branch_id = ok.branch_id;
  delete from stock_levels bad where bad.variant_id = v_bad
    and exists (select 1 from stock_levels ok where ok.variant_id = v_ok and ok.branch_id = bad.branch_id);
  update stock_levels set variant_id = v_ok where variant_id = v_bad;

  update stock_receipt_lines set variant_id = v_ok where variant_id = v_bad;
  update stock_movements set variant_id = v_ok where variant_id = v_bad;
  update sale_lines set variant_id = v_ok, variant_name = ok_name where variant_id = v_bad;

  -- Tannarx: ko'chgan kirimlar bo'yicha o'rtacha (forma noto'g'ri variant tannarxini yozib yuborgan bo'lishi mumkin)
  update stock_levels sl set cost_price = c.avg from (
    select r.branch_id, sum(l.total_cost) / nullif(sum(l.qty_base), 0) as avg
    from stock_receipt_lines l join stock_receipts r on r.id = l.receipt_id where l.variant_id = v_ok group by 1
  ) c where sl.variant_id = v_ok and sl.branch_id = c.branch_id and c.avg > 0;

  insert into audit_logs (user_name, action, module, target_id, target_name, details)
    select 'Tizim', 'edit', 'Mahsulotlar', p::text, name, format('Tuzatish: qoldiq va tarix "%s" variantiga ko''chirildi', ok_name) from products where id = p;
  raise notice 'Tayyor: qoldiq va tarix "%" variantiga ko''chirildi', ok_name;
end $$;
commit;
