-- ORVEX ERP migration 20261128171004 · workspace_member_role_administration
-- Captured from the applied Supabase migration history.


alter table public.organization_members add column if not exists email text;
alter table public.organization_members add column if not exists display_name text;

create or replace function public.create_organization(p_name text)
returns uuid language plpgsql security invoker set search_path = ''
as $$
declare v_user_id uuid:=auth.uid(); v_org_id uuid; v_name text:=nullif(trim(p_name),'');
begin
  if v_user_id is null then raise exception 'Authentication required'; end if;
  if v_name is null or length(v_name)<2 or length(v_name)>120 then raise exception 'Organization name must contain 2 to 120 characters'; end if;
  insert into public.organizations(name,slug,created_by)
    values(v_name,regexp_replace(lower(v_name),'[^a-z0-9]+','-','g')||'-'||left(gen_random_uuid()::text,8),v_user_id)
    returning id into v_org_id;
  insert into public.organization_members(organization_id,user_id,role,email,display_name)
    values(v_org_id,v_user_id,'owner',auth.jwt()->>'email',coalesce(auth.jwt()->'user_metadata'->>'full_name',auth.jwt()->>'email'));
  insert into public.warehouses(organization_id,code,name,is_default) values(v_org_id,'MAIN','Magazzino principale',true);
  insert into public.company_settings(organization_id,legal_name,currency,timezone) values(v_org_id,v_name,'EUR','Europe/Rome');
  return v_org_id;
end;
$$;
revoke all on function public.create_organization(text) from public,anon;
grant execute on function public.create_organization(text) to authenticated;

create or replace function private.accept_org_invitation(p_token text)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_inv public.organization_invitations%rowtype; v_email text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  v_email:=lower(coalesce(auth.jwt()->>'email',''));
  if length(coalesce(p_token,''))<32 then raise exception 'Invalid invitation'; end if;
  select * into v_inv from public.organization_invitations i
    where i.token_hash=encode(extensions.digest(p_token,'sha256'),'hex')
      and i.accepted_at is null and i.expires_at>now()
    limit 1 for update;
  if not found or lower(v_inv.email)<>v_email then raise exception 'Invitation invalid, expired, or email mismatch'; end if;
  insert into public.organization_members(organization_id,user_id,role,email,display_name)
    values(v_inv.organization_id,auth.uid(),v_inv.role,v_email,coalesce(auth.jwt()->'user_metadata'->>'full_name',v_email))
    on conflict(organization_id,user_id) do nothing;
  update public.organization_invitations set accepted_at=now() where id=v_inv.id;
  insert into public.notifications(organization_id,user_id,title,body,category)
    values(v_inv.organization_id,auth.uid(),'Accesso workspace attivato','Sei entrato nel workspace aziendale.','system');
  return v_inv.organization_id;
end;
$$;
revoke all on function private.accept_org_invitation(text) from public,anon;
grant execute on function private.accept_org_invitation(text) to authenticated;

create or replace function private.update_member_role(p_member_id uuid,p_role text)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_member public.organization_members%rowtype; v_actor_role text; v_owner_count integer;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if p_role not in ('owner','admin','manager','finance','sales','hr','employee') then raise exception 'Invalid role'; end if;
  select * into v_member from public.organization_members where id=p_member_id for update;
  if not found then raise exception 'Member not found'; end if;
  select role into v_actor_role from public.organization_members where organization_id=v_member.organization_id and user_id=auth.uid();
  if v_actor_role not in ('owner','admin') then raise exception 'Only owners and admins can manage roles'; end if;
  if v_actor_role='admin' and (p_role in ('owner','admin') or v_member.role in ('owner','admin')) then
    raise exception 'Admins cannot grant or change owner/admin roles';
  end if;
  if v_member.role='owner' and p_role<>'owner' then
    select count(*) into v_owner_count from public.organization_members where organization_id=v_member.organization_id and role='owner';
    if v_owner_count<=1 then raise exception 'The workspace must retain at least one owner'; end if;
  end if;
  update public.organization_members set role=p_role where id=p_member_id;
  return p_member_id;
end;
$$;
revoke all on function private.update_member_role(uuid,text) from public,anon;
grant execute on function private.update_member_role(uuid,text) to authenticated;
create or replace function public.update_member_role(p_member_id uuid,p_role text)
returns uuid language sql security invoker set search_path = ''
as $$ select private.update_member_role(p_member_id,p_role); $$;
revoke all on function public.update_member_role(uuid,text) from public,anon;
grant execute on function public.update_member_role(uuid,text) to authenticated;

create or replace function private.remove_organization_member(p_member_id uuid)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_member public.organization_members%rowtype; v_actor_role text; v_owner_count integer;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_member from public.organization_members where id=p_member_id for update;
  if not found then raise exception 'Member not found'; end if;
  select role into v_actor_role from public.organization_members where organization_id=v_member.organization_id and user_id=auth.uid();
  if v_actor_role not in ('owner','admin') then raise exception 'Only owners and admins can remove members'; end if;
  if v_actor_role='admin' and v_member.role in ('owner','admin') then raise exception 'Admins cannot remove owners or other admins'; end if;
  if v_member.role='owner' then
    select count(*) into v_owner_count from public.organization_members where organization_id=v_member.organization_id and role='owner';
    if v_owner_count<=1 then raise exception 'The workspace must retain at least one owner'; end if;
  end if;
  delete from public.organization_members where id=p_member_id;
  return p_member_id;
end;
$$;
revoke all on function private.remove_organization_member(uuid) from public,anon;
grant execute on function private.remove_organization_member(uuid) to authenticated;
create or replace function public.remove_organization_member(p_member_id uuid)
returns uuid language sql security invoker set search_path = ''
as $$ select private.remove_organization_member(p_member_id); $$;
revoke all on function public.remove_organization_member(uuid) from public,anon;
grant execute on function public.remove_organization_member(uuid) to authenticated;
