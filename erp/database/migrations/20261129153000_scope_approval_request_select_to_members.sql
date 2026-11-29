-- A user may see their own approval requests only while they remain a member of that organization.
-- Previously, requested_by = auth.uid() could bypass the organization-membership check.
DROP POLICY IF EXISTS approval_requests_select ON public.approval_requests;

CREATE POLICY approval_requests_select
ON public.approval_requests
FOR SELECT
TO authenticated
USING (
  private.has_org_role(organization_id, NULL::text[])
  AND (
    private.has_org_role(
      organization_id,
      ARRAY['owner','admin','manager','finance','sales','hr']::text[]
    )
    OR requested_by = (SELECT auth.uid())
  )
);
