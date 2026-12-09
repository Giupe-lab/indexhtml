-- ORVEX ERP migration 20261128170549 · approval_decisions_and_audit_coverage
-- Captured from the applied Supabase migration history.


create or replace function private.decide_approval_request(p_request_id uuid,p_decision text,p_note text default null)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_request public.approval_requests%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if p_decision not in ('approved','rejected') then raise exception 'Invalid decision'; end if;
  select * into v_request from public.approval_requests where id=p_request_id for update;
  if not found or not private.has_org_role(v_request.organization_id,array['owner','admin','manager']) then
    raise exception 'Request not found or approval permission denied';
  end if;
  if v_request.status<>'pending' then raise exception 'This request has already been processed'; end if;
  update public.approval_requests set status=p_decision,decided_by=auth.uid(),decided_at=now(),decision_note=nullif(trim(p_note),'')
    where id=p_request_id;
  insert into public.notifications(organization_id,user_id,title,body,category)
    values(v_request.organization_id,v_request.requested_by,
      case when p_decision='approved' then 'Richiesta approvata' else 'Richiesta rifiutata' end,
      v_request.title||case when nullif(trim(p_note),'') is null then '' else ' · '||trim(p_note) end,
      'approval');
  return p_request_id;
end;
$$;
revoke all on function private.decide_approval_request(uuid,text,text) from public,anon;
grant execute on function private.decide_approval_request(uuid,text,text) to authenticated;
create or replace function public.decide_approval_request(p_request_id uuid,p_decision text,p_note text default null)
returns uuid language sql security invoker set search_path = ''
as $$ select private.decide_approval_request(p_request_id,p_decision,p_note); $$;
revoke all on function public.decide_approval_request(uuid,text,text) from public,anon;
grant execute on function public.decide_approval_request(uuid,text,text) to authenticated;

-- Expand audit coverage to the newly introduced business tables.
do $$
declare t text;
begin
  foreach t in array array[
    'suppliers','warehouses','warehouse_stock','sales_quote_items','sales_order_items',
    'purchase_order_items','approval_steps','organization_invitations','company_settings'
  ] loop
    execute format('drop trigger if exists %I_audit on public.%I',t,t);
    execute format('create trigger %I_audit after insert or update or delete on public.%I for each row execute function private.write_audit_log()',t,t);
  end loop;
end $$;
