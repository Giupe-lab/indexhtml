-- ORVEX ERP migration 20261128171215 · isolate_workspace_bootstrap_from_direct_dml
-- Captured from the applied Supabase migration history.


create or replace function private.create_organization(p_name text)
returns uuid language plpgsql security definer set search_path = ''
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
revoke all on function private.create_organization(text) from public,anon;
grant execute on function private.create_organization(text) to authenticated;
create or replace function public.create_organization(p_name text)
returns uuid language sql security invoker set search_path = ''
as $$ select private.create_organization(p_name); $$;
revoke all on function public.create_organization(text) from public,anon;
grant execute on function public.create_organization(text) to authenticated;

revoke insert,update,delete on public.organization_members from authenticated;
revoke insert on public.organizations from authenticated;
