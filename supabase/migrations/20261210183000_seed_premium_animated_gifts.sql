-- Register the four supplied premium animated gifts without publishing them yet.
insert into public.gifts
  (id, name, price, icon, active, description, image_url, animation_url, category)
values
  ('luxury_spirit', 'روح', 100000, '✨', false, 'هدية فخمة متحركة — تفعيلها بعد اختبار المعاينة.', null, 'https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/gifts/luxury/hanatanyen_pindown.io_1796830205%20%D9%87%D8%AF%D9%8A%D8%A9%20%D9%81%D8%AE%D9%85%D8%A9%20%D8%B1%D9%88%D8%AD.mp4', 'special'),
  ('luxury_queen', 'الملكة الفخمة', 150000, '👑', false, 'هدية فخمة متحركة — تفعيلها بعد اختبار المعاينة.', null, 'https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/gifts/luxury/LibraKoreaMT_pindown.io_1796832108%D9%87%D8%AF%D9%8A%D8%A9%20%D9%81%D8%AE%D9%85%D8%A9%20%D9%85%D9%84%D9%83%D8%A9.mp4', 'special'),
  ('luxury_palace', 'القصر الفخم', 200000, '🏰', false, 'هدية فخمة متحركة — تفعيلها بعد اختبار المعاينة.', null, 'https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/gifts/luxury/gumenyuk0995_pindown.io_1796832915%20%D9%87%D8%AF%D9%8A%D8%A9%20%D9%81%D8%AE%D9%85%D8%A9%20%D8%A7%D9%84%D9%82%D8%B5%D8%B1.mp4', 'special'),
  ('luxury_cannon_gift', 'هدية المدفع', 250000, '🎆', false, 'هدية فخمة متحركة — تفعيلها بعد اختبار المعاينة.', null, 'https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/assets/gifts/luxury/bayramovaraya56_pindown.io_1796832864%20%D9%87%D8%AF%D9%8A%D8%A9%20%D9%85%D8%AF%D9%81%D8%B9.mp4', 'special')
on conflict (id) do update set
  name = excluded.name,
  price = excluded.price,
  icon = excluded.icon,
  description = excluded.description,
  animation_url = excluded.animation_url,
  category = excluded.category;
