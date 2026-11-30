-- Add the owner-designed MANAGER VIP profile frame to the admin-managed catalog.
-- It remains hidden from the public store until the owner reviews and activates it.
insert into public.shop_items
  (id,name,item_type,price,rarity,visual_key,active,description,image_url,animation_url,duration_days)
values
  ('manager_vip_frame','MANAGER VIP','profile_frame',0,'إداري','manager_vip_frame',false,
   'إطار إداري خاص بتصميم المالك، مع لمعان ذهبي متحرك داخل HAMSAT. مخصص للإهداء الإداري بعد المراجعة.',
   'https://i.ibb.co/Ng0fgdGS/hamsat-manager-frame-png.png',null,0)
on conflict (id) do update
set name=excluded.name,
    item_type=excluded.item_type,
    visual_key=excluded.visual_key,
    description=excluded.description,
    image_url=excluded.image_url,
    animation_url=null,
    duration_days=0,
    active=false;
