-- Trigger functions are invoked by PostgreSQL triggers, not by anonymous API callers.
-- Revoke direct EXECUTE from anon for every existing public-schema function.
REVOKE ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA public FROM anon;
