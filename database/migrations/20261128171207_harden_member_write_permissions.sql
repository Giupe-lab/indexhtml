-- ORVEX ERP migration 20261128171207 · harden_member_write_permissions
-- Captured from the applied Supabase migration history.


-- Close direct membership DML paths; role changes/removals use guarded RPCs.
drop policy if exists memberships_insert on public.organization_members;
create policy memberships_insert on public.organization_members for insert to authenticated
  with check (
    (user_id=(select auth.uid()) and role='owner'
      and exists(select 1 from public.organizations o where o.id=organization_id and o.created_by=(select auth.uid())))
    or private.has_org_role(organization_id,array['owner'])
    or (role not in ('owner','admin') and private.has_org_role(organization_id,array['admin']))
  );
revoke update,delete on public.organization_members from authenticated;

create or replace function public.create_org_invitation(p_email text,p_role text default 'employee')
returns text language plpgsql security invoker set search_path = ''
as $$
declare v_org uuid; v_token text; v_email text:=lower(trim(p_email)); v_actor_role text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if v_email is null or v_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then raise exception 'Valid email required'; end if;
  if p_role not in ('admin','manager','finance','sales','hr','employee') then raise exception 'Invalid invitation role'; end if;
  select m.organization_id,m.role into v_org,v_actor_role from public.organization_members m
    where m.user_id=auth.uid() and m.role in ('owner','admin') limit 1;
  if v_org is null then raise exception 'Only owners and admins can invite members'; end if;
  if v_actor_role='admin' and p_role='admin' then raise exception 'Only an owner can invite another admin'; end if;
  v_token:=encode(extensions.gen_random_bytes(32),'hex');
  insert into public.organization_invitations(organization_id,email,role,token_hash,invited_by)
    values(v_org,v_email,p_role,encode(extensions.digest(v_token,'sha256'),'hex'),auth.uid())
    on conflict(organization_id,email) do update set
      role=excluded.role,token_hash=excluded.token_hash,invited_by=excluded.invited_by,
      expires_at=now()+interval '7 days',accepted_at=null,created_at=now();
  return v_token;
end;
$$;
revoke all on function public.create_org_invitation(text,text) from public,anon;
grant execute on function public.create_org_invitation(text,text) to authenticated;
