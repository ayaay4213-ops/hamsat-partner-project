import 'package:flutter/material.dart';

import '../../../core/theme/hamsat_theme.dart';

class HamsatMembershipScreen extends StatelessWidget {
  const HamsatMembershipScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: HamsatColors.background,
        appBar: AppBar(
          title: const Text('الأرستقراطية VIP'),
          backgroundColor: HamsatColors.scaffoldTop,
          foregroundColor: HamsatColors.gold,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [Color(0xFF302315), Color(0xFF17120D)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: HamsatColors.gold.withValues(alpha: .42)),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.workspace_premium_rounded,
                        color: HamsatColors.gold, size: 54),
                    SizedBox(height: 14),
                    Text('HAMSAT MEMBERSHIP',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFFE7CB91),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                        )),
                    SizedBox(height: 8),
                    Text('الأرستقراطية والعضويات الملكية',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFFF4E7CC),
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        )),
                    SizedBox(height: 10),
                    Text(
                      'مساحة عضويات VIP والنبيل في همسات. ستظهر تفاصيل المزايا والشارات وشروط الاشتراك هنا عند اعتمادها.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFFC8B99F),
                        height: 1.7,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _membershipCard(
                title: 'عضوية VIP',
                subtitle: 'تجربة كبار الشخصيات',
                icon: Icons.workspace_premium_rounded,
                colors: const [Color(0xFF176044), Color(0xFF0C2D22)],
              ),
              const SizedBox(height: 12),
              _membershipCard(
                title: 'النبيل',
                subtitle: 'المزايا والشارات الملكية',
                icon: Icons.military_tech_rounded,
                colors: const [Color(0xFF6E1D20), Color(0xFF2C0E10)],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: HamsatColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: HamsatColors.gold.withValues(alpha: .2)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded,
                        color: HamsatColors.gold, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'هذه الصفحة تعرض حالة القسم الحالية فقط. لا يوجد شراء أو خصم عملات مفعّل من هنا، ولن يتم احتساب أي رسوم قبل اعتماد نظام العضويات رسمياً.',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          color: Colors.white70,
                          height: 1.6,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _membershipCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> colors,
  }) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: colors,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: HamsatColors.gold.withValues(alpha: .48)),
        ),
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            Icon(icon, color: const Color(0xFFFFE8B0), size: 32),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                        color: Color(0xFFFFF0C9),
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      )),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: const TextStyle(
                        color: Color(0xFFE1CFA8),
                        fontSize: 11,
                      )),
                ],
              ),
            ),
            const Text('قريباً',
                style: TextStyle(
                  color: Color(0xFFFFE8B0),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                )),
          ],
        ),
      );
}
