-- ORVEX ERP security hardening
-- RLS does not protect TRUNCATE, so application roles must not hold this privilege.
REVOKE TRUNCATE ON ALL TABLES IN SCHEMA public FROM anon, authenticated;

-- Apply to future tables created by the postgres migration role.
ALTER DEFAULT PRIVILEGES IN SCHEMA public
REVOKE TRUNCATE ON TABLES FROM anon, authenticated;
