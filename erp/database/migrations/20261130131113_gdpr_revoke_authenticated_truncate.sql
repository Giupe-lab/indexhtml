-- ORVEX ERP: prevent authenticated client sessions from truncating tenant data.
-- This migration is safe on a fresh buyer project and does not change existing rows.
REVOKE TRUNCATE ON ALL TABLES IN SCHEMA public FROM authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE TRUNCATE ON TABLES FROM authenticated;
