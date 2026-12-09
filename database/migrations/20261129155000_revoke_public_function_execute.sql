-- PostgreSQL grants EXECUTE to PUBLIC on new functions unless default privileges are changed.
-- Remove inherited PUBLIC execution on current public-schema functions and close the default.
REVOKE ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
