-- ORVEX ERP migration 20261130131000 · remove_duplicate_stock_payment_triggers
-- Remove temporary ledger/payment recalculation triggers introduced during review.
-- The established RPC workflows already update warehouse balances, product stock and invoice payment totals.
-- Keeping a second trigger path would duplicate the business logic and create unnecessary coupling.

drop trigger if exists stock_movement_sync on public.stock_movements;
drop trigger if exists invoice_payment_totals_sync on public.invoice_payments;

drop function if exists public.sync_stock_movement();
drop function if exists public.rebuild_warehouse_product_stock(uuid, uuid, uuid);
drop function if exists public.sync_invoice_payment_totals();
drop function if exists public.rebuild_invoice_payment_totals(uuid, uuid);
