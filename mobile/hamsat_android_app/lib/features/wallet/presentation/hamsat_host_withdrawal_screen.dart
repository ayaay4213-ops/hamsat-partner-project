import 'package:flutter/material.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatHostWithdrawalScreen extends StatelessWidget {
  const HamsatHostWithdrawalScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: HamsatColors.background,
        appBar: AppBar(
          backgroundColor: HamsatColors.scaffoldTop,
          foregroundColor: HamsatColors.gold,
          title: const Text('سحب الماسات'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: HamsatColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: HamsatColors.gold.withValues(alpha: .35),
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.diamond_outlined,
                    color: HamsatColors.gold,
                    size: 46,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'نظام سحب الماسات قيد التجهيز',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: HamsatColors.gold,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'الحد الأدنى الذي اعتمدناه لطلب السحب هو 100,000 ماسة.',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, height: 1.6),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'لم نحدد بعد سعر تحويل الماسة إلى العملة، ولم نفعّل وسيلة دفع واستلام موثقة. لذلك أوقفنا استقبال طلبات السحب مؤقتًا حتى لا يظهر رصيد أو طلب لا يمكن تسويته فعليًا.',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.7,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _infoRow(
              Icons.account_balance_wallet_outlined,
              'Coins',
              'رصيد للشراء وإرسال الهدايا داخل التطبيق، وليس رصيد سحب.',
            ),
            _infoRow(
              Icons.diamond_outlined,
              'Diamonds',
              'استحقاق المضيف من الهدايا المدفوعة المؤهلة بعد تشغيل دفتر الماسات.',
            ),
            _infoRow(
              Icons.verified_user_outlined,
              'حماية الأرباح',
              'لن نعرض طلب سحب ناجحًا قبل التحقق من الرصيد وسعر التحويل وطريقة الدفع.',
            ),
            const SizedBox(height: 12),
            const Text(
              'سيظهر زر طلب السحب هنا بعد اكتمال دفتر الماسات، واعتماد سعر التحويل، وتجهيز وسيلة دفع قانونية وموثقة.',
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 11, height: 1.6),
            ),
          ],
        ),
      );

  static Widget _infoRow(IconData icon, String title, String description) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: HamsatColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: HamsatColors.gold.withValues(alpha: .14),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: HamsatColors.gold, size: 23),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    title,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      color: HamsatColors.gold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
