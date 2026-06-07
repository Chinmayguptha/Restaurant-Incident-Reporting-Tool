-- Run AFTER creating bucket "incident-images" (public) in Supabase Storage UI

create policy "incident_images_read"
on storage.objects for select
using (bucket_id = 'incident-images');

create policy "incident_images_upload"
on storage.objects for insert to authenticated
with check (bucket_id = 'incident-images');
