-- Publish the approved premium animated gifts in the room gift picker.
update public.gifts
set active = true
where id in ('luxury_spirit','luxury_queen','luxury_palace','luxury_cannon_gift')
  and category = 'special'
  and price in (100000,150000,200000,250000)
  and animation_url is not null;
