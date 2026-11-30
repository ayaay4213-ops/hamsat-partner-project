-- HAMSAT: approved catalog pricing proposal, staged for owner review only.
-- Premium room backgrounds and profile frames expire 10 days after each purchase.
-- The two free room backgrounds remain permanent. All 30 items remain hidden pending owner approval.
with proposed(id, price, duration_days, rarity) as (
  values
    ('free_01_queen_girl', 0, 0, 'مجاني'),
    ('free_02_moonlit_terrace', 0, 0, 'مجاني'),
    ('free_03_gamer_girl', 10000, 10, 'مميز'),
    ('free_04_neon_controller', 15000, 10, 'مميز'),
    ('free_05_royal_teddy', 20000, 10, 'مميز'),
    ('free_06_ribbon_girl', 25000, 10, 'نادر'),
    ('premium_07_gaming_throne', 30000, 10, 'نادر'),
    ('premium_08_magic_stars', 30000, 10, 'نادر'),
    ('premium_09_royal_kitten', 35000, 10, 'أسطوري'),
    ('premium_10_flower_girl', 35000, 10, 'أسطوري'),
    ('premium_11_fantasy_castle', 40000, 10, 'أسطوري'),
    ('premium_12_cat_headphones', 40000, 10, 'أسطوري'),
    ('profile_orig_01_royal_crown', 40000, 10, 'أسطوري'),
    ('profile_orig_02_rose_pearl', 15000, 10, 'مميز'),
    ('profile_orig_03_purple_crystal', 30000, 10, 'نادر'),
    ('profile_orig_04_neon_gamer', 20000, 10, 'مميز'),
    ('profile_orig_05_hearts_butterflies', 15000, 10, 'مميز'),
    ('profile_orig_06_celestial_moon', 25000, 10, 'نادر'),
    ('profile_orig_07_ice_snowflake', 25000, 10, 'نادر'),
    ('profile_orig_08_black_gold_royal', 35000, 10, 'أسطوري'),
    ('profile_orig_09_kawaii_cat', 10000, 10, 'مميز'),
    ('profile_ref_01_royal_gold_crown', 40000, 10, 'أسطوري'),
    ('profile_ref_02_pink_roses_pearls', 20000, 10, 'مميز'),
    ('profile_ref_03_purple_crystal_queen', 40000, 10, 'أسطوري'),
    ('profile_ref_04_neon_gamer_headset', 25000, 10, 'نادر'),
    ('profile_ref_05_pink_hearts_butterflies', 20000, 10, 'مميز'),
    ('profile_ref_06_emerald_celestial_moon', 30000, 10, 'نادر'),
    ('profile_ref_07_ice_blue_snowflakes', 25000, 10, 'نادر'),
    ('profile_ref_08_black_gold_rose', 35000, 10, 'أسطوري'),
    ('profile_ref_09_purple_cat_bows', 15000, 10, 'مميز')
)
update public.shop_items as item
   set price = proposed.price,
       duration_days = proposed.duration_days,
       rarity = proposed.rarity,
       active = false
  from proposed
 where item.id = proposed.id
   and item.item_type in ('room_background','profile_frame');

-- Safety assertion: do not silently pass if any expected catalog entry is missing.
do $$
declare
  expected_count integer := 30;
  actual_count integer;
begin
  select count(*) into actual_count
    from public.shop_items
   where id in ('free_01_queen_girl', 'free_02_moonlit_terrace', 'free_03_gamer_girl', 'free_04_neon_controller', 'free_05_royal_teddy', 'free_06_ribbon_girl', 'premium_07_gaming_throne', 'premium_08_magic_stars', 'premium_09_royal_kitten', 'premium_10_flower_girl', 'premium_11_fantasy_castle', 'premium_12_cat_headphones', 'profile_orig_01_royal_crown', 'profile_orig_02_rose_pearl', 'profile_orig_03_purple_crystal', 'profile_orig_04_neon_gamer', 'profile_orig_05_hearts_butterflies', 'profile_orig_06_celestial_moon', 'profile_orig_07_ice_snowflake', 'profile_orig_08_black_gold_royal', 'profile_orig_09_kawaii_cat', 'profile_ref_01_royal_gold_crown', 'profile_ref_02_pink_roses_pearls', 'profile_ref_03_purple_crystal_queen', 'profile_ref_04_neon_gamer_headset', 'profile_ref_05_pink_hearts_butterflies', 'profile_ref_06_emerald_celestial_moon', 'profile_ref_07_ice_blue_snowflakes', 'profile_ref_08_black_gold_rose', 'profile_ref_09_purple_cat_bows')
     and item_type in ('room_background','profile_frame');
  if actual_count <> expected_count then
    raise exception 'Expected % HAMSAT background/frame catalog items, found %', expected_count, actual_count;
  end if;
end $$;
