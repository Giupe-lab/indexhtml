-- ORVEX ERP migration 20261128171313 · scope_invitation_creation_to_workspace
-- Captured from the applied Supabase migration history.


drop function if exists public.create_org_invitation(text,text);
create or replace function public.create_org_invitation(p_org_id uuid,p_email text,p_role text default 'employee')
returns text language plpgsql security invoker set search_path = ''
as $$
declare v_token text; v_email text:=lower(trim(p_email)); v_actor_role text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if v_email is null or v_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then raise exception 'Valid email required'; end if;
  if p_role not in ('admin','manager','finance','sales','hr','employee') then raise exception 'Invalid invitation role'; end if;
  select m.role into v_actor_role from public.organization_members m
    where m.organization_id=p_org_id and m.user_id=auth.uid();
  if v_actor_role not in ('owner','admin') then raise exception 'Only owners and admins of this workspace can invite members'; end if;
  if v_actor_role='admin' and p_role='admin' then raise exception 'Only an owner can invite another admin'; end if;
  v_token:=encode(extensions.gen_random_bytes(32),'hex');
  insert into public.organization_invitations(organization_id,email,role,token_hash,invited_by)
    values(p_org_id,v_email,p_role,encode(extensions.digest(v_token,'sha256'),'hex'),auth.uid())
    on conflict(organization_id,email) do update set
      role=excluded.role,token_hash=excluded.token_hash,invited_by=excluded.invited_by,
      expires_at=now()+interval '7 days',accepted_at=null,created_at=now();
  return v_token;
end;
$$;
revoke all on function public.create_org_invitation(uuid,text,text) from public,anon;
grant execute on function public.create_org_invitation(uuid,text,text) to authenticated;
