-- ORVEX ERP migration 20261128170256 · fix_invitation_crypto_schema
-- Captured from the applied Supabase migration history.


create or replace function public.create_org_invitation(p_email text,p_role text default 'employee')
returns text language plpgsql security invoker set search_path = ''
as $$
declare v_org uuid; v_token text; v_email text := lower(trim(p_email));
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if v_email is null or v_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then raise exception 'Valid email required'; end if;
  if p_role not in ('admin','manager','finance','sales','hr','employee') then raise exception 'Invalid invitation role'; end if;
  select m.organization_id into v_org from public.organization_members m
    where m.user_id=auth.uid() and m.role in ('owner','admin') limit 1;
  if v_org is null then raise exception 'Only owners and admins can invite members'; end if;
  v_token := encode(extensions.gen_random_bytes(32),'hex');
  insert into public.organization_invitations(organization_id,email,role,token_hash,invited_by)
  values(v_org,v_email,p_role,encode(extensions.digest(v_token,'sha256'),'hex'),auth.uid())
  on conflict (organization_id,email) do update set
    role=excluded.role,token_hash=excluded.token_hash,invited_by=excluded.invited_by,
    expires_at=now()+interval '7 days',accepted_at=null,created_at=now();
  return v_token;
end;
$$;
create or replace function public.accept_org_invitation(p_token text)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_inv public.organization_invitations%rowtype; v_email text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  v_email := lower(coalesce(auth.jwt()->>'email',''));
  if length(coalesce(p_token,'')) < 32 then raise exception 'Invalid invitation'; end if;
  select * into v_inv from public.organization_invitations i
    where i.token_hash=encode(extensions.digest(p_token,'sha256'),'hex')
      and i.accepted_at is null and i.expires_at>now()
    limit 1 for update;
  if not found or lower(v_inv.email)<>v_email then raise exception 'Invitation invalid, expired, or email mismatch'; end if;
  insert into public.organization_members(organization_id,user_id,role)
    values(v_inv.organization_id,auth.uid(),v_inv.role)
    on conflict (organization_id,user_id) do nothing;
  update public.organization_invitations set accepted_at=now() where id=v_inv.id;
  insert into public.notifications(organization_id,user_id,title,body,category)
    values(v_inv.organization_id,auth.uid(),'Accesso workspace attivato','Sei entrato nel workspace aziendale.','system');
  return v_inv.organization_id;
end;
$$;
