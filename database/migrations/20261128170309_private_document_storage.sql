-- ORVEX ERP migration 20261128170309 · private_document_storage
-- Captured from the applied Supabase migration history.


insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('orvex-documents','orvex-documents',false,20971520,
  array['application/pdf','image/png','image/jpeg','image/webp','text/plain','application/vnd.openxmlformats-officedocument.wordprocessingml.document','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'])
on conflict (id) do update set public=false,file_size_limit=20971520,allowed_mime_types=excluded.allowed_mime_types;

drop policy if exists orvex_documents_select on storage.objects;
drop policy if exists orvex_documents_insert on storage.objects;
drop policy if exists orvex_documents_update on storage.objects;
drop policy if exists orvex_documents_delete on storage.objects;

create policy orvex_documents_select on storage.objects
for select to authenticated using (
  bucket_id='orvex-documents'
  and case when (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    then private.has_org_role(((storage.foldername(name))[1])::uuid,null) else false end
);
create policy orvex_documents_insert on storage.objects
for insert to authenticated with check (
  bucket_id='orvex-documents'
  and case when (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    then private.has_org_role(((storage.foldername(name))[1])::uuid,array['owner','admin','manager','finance','sales','hr']) else false end
);
create policy orvex_documents_update on storage.objects
for update to authenticated using (
  bucket_id='orvex-documents'
  and case when (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    then private.has_org_role(((storage.foldername(name))[1])::uuid,array['owner','admin']) else false end
) with check (
  bucket_id='orvex-documents'
  and case when (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    then private.has_org_role(((storage.foldername(name))[1])::uuid,array['owner','admin']) else false end
);
create policy orvex_documents_delete on storage.objects
for delete to authenticated using (
  bucket_id='orvex-documents'
  and case when (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    then private.has_org_role(((storage.foldername(name))[1])::uuid,array['owner','admin']) else false end
);
