import 'package:flutter/material.dart';

void main() => runApp(const HamSakhtemanApp());

const ink = Color(0xFF172554);
const blue = Color(0xFF2563EB);
const pale = Color(0xFFF3F6FC);
const green = Color(0xFF059669);

class HamSakhtemanApp extends StatelessWidget {
  const HamSakhtemanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'هم‌ساختمان',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: blue),
        scaffoldBackgroundColor: pale,
        fontFamily: 'Roboto',
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  final units = List.generate(12, (i) => {
    'unit': 'واحد ${i + 1}',
    'resident': ['آقای احمدی','خانم رضایی','آقای کریمی','خانم محمدی'][i % 4],
    'status': i % 4 == 1 ? 'بدهکار' : 'تسویه',
  });

  @override
  Widget build(BuildContext context) {
    final pages = [
      _dashboard(),
      _unitsPage(),
      _paymentsPage(),
      _morePage(),
    ];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: const Row(children: [
            Icon(Icons.apartment_rounded, color: blue, size: 28),
            SizedBox(width: 8),
            Text('هم‌ساختمان', style: TextStyle(fontWeight: FontWeight.w900, color: ink)),
          ]),
          actions: [
            IconButton(onPressed: () => _message('اعلان‌ها در نسخه بعدی فعال می‌شوند.'), icon: const Icon(Icons.notifications_none_rounded)),
          ],
        ),
        body: SafeArea(child: pages[tab]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (v) => setState(() => tab = v),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'خانه'),
            NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'واحدها'),
            NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'مالی'),
            NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'بیشتر'),
          ],
        ),
      ),
    );
  }

  Widget _dashboard() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF1D4ED8), Color(0xFF6366F1)]),
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('مدیریت هوشمند ساختمان شما', style: TextStyle(color: Colors.white70, fontSize: 13)),
          SizedBox(height: 8),
          Text('ساختمان هم‌ساختمان', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          SizedBox(height: 18),
          Row(children: [
            Icon(Icons.apartment, color: Colors.white, size: 30),
            SizedBox(width: 8),
            Text('۱۲ واحد  •  ۴ طبقه', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ]),
        ]),
      ),
      const SizedBox(height: 18),
      const Text('خلاصه وضعیت مالی', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: ink)),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _stat('شارژ ماهانه هر واحد', '۱,۲۰۰,۰۰۰', 'تومان', Icons.receipt_long, blue)),
        const SizedBox(width: 10),
        Expanded(child: _stat('بدهی ثبت‌شده', '۳,۶۰۰,۰۰۰', 'تومان', Icons.pending_actions, Colors.deepOrange)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _stat('پرداخت‌های ماه', '۱۰', 'واحد', Icons.check_circle_outline, green)),
        const SizedBox(width: 10),
        Expanded(child: _stat('هزینه‌های ثبت‌شده', '۸,۴۰۰,۰۰۰', 'تومان', Icons.payments_outlined, Colors.purple)),
      ]),
      const SizedBox(height: 20),
      const Text('دسترسی سریع', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: ink)),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 2.8,
        children: [
          _shortcut('ثبت پرداخت', Icons.add_card, blue, () => setState(() => tab = 2)),
          _shortcut('لیست واحدها', Icons.people_alt_outlined, green, () => setState(() => tab = 1)),
          _shortcut('ثبت هزینه', Icons.post_add, Colors.deepOrange, () => _message('فرم ثبت هزینه در مرحله بعد تکمیل می‌شود.')),
          _shortcut('گزارش ساختمان', Icons.bar_chart, Colors.purple, () => _message('گزارش‌های تفصیلی در مرحله بعد اضافه می‌شوند.')),
        ],
      ),
    ],
  );

  Widget _stat(String title, String value, String unit, IconData icon, Color color) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: color),
      const SizedBox(height: 10),
      Text(title, style: const TextStyle(fontSize: 11, color: Colors.black54)),
      const SizedBox(height: 5),
      Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: ink)),
      Text(unit, style: const TextStyle(fontSize: 11, color: Colors.black45)),
    ]),
  );

  Widget _shortcut(String title, IconData icon, Color color, VoidCallback action) => InkWell(
    onTap: action,
    borderRadius: BorderRadius.circular(15),
    child: Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(children: [
        CircleAvatar(backgroundColor: color.withOpacity(.12), child: Icon(icon, color: color, size: 20)),
        const SizedBox(width: 9),
        Flexible(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
      ]),
    ),
  );

  Widget _unitsPage() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text('واحدهای ساختمان', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: ink)),
      const SizedBox(height: 5),
      const Text('فهرست نمونه ۱۲ واحد ساختمان', style: TextStyle(color: Colors.black54)),
      const SizedBox(height: 12),
      ...units.map((u) => Card(
        color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 9),
        child: ListTile(
          leading: CircleAvatar(backgroundColor: const Color(0xFFEFF4FF), child: Text(u['unit']!.replaceAll('واحد ', ''), style: const TextStyle(color: blue, fontWeight: FontWeight.bold))),
          title: Text(u['unit']!, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(u['resident']!),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: u['status'] == 'تسویه' ? const Color(0xFFE7F8F0) : const Color(0xFFFFF1E8), borderRadius: BorderRadius.circular(20)),
            child: Text(u['status']!, style: TextStyle(color: u['status'] == 'تسویه' ? green : Colors.deepOrange, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ),
      )),
    ],
  );

  Widget _paymentsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('امور مالی', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: ink)),
    const SizedBox(height: 12),
    _financeTile('شارژ ماه جاری', '۱,۲۰۰,۰۰۰ تومان', Icons.receipt, blue),
    _financeTile('پرداخت‌های ثبت‌شده', '۱۰ پرداخت', Icons.verified, green),
    _financeTile('مانده بدهی ساختمان', '۳,۶۰۰,۰۰۰ تومان', Icons.warning_amber, Colors.deepOrange),
    const SizedBox(height: 12),
    FilledButton.icon(onPressed: () => _message('ثبت پرداخت در نسخه نمایشی است؛ اتصال به درگاه هنوز انجام نشده.'), icon: const Icon(Icons.add), label: const Text('ثبت پرداخت جدید')),
  ]);

  Widget _financeTile(String title, String value, IconData icon, Color color) => Card(
    color: Colors.white, elevation: 0, child: ListTile(
      leading: Icon(icon, color: color, size: 28),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(value),
      trailing: const Icon(Icons.chevron_left),
    ),
  );

  Widget _morePage() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('امکانات ساختمان', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: ink)),
    _financeTile('اطلاعیه‌ها', 'پیام‌های مدیر ساختمان', Icons.campaign, blue),
    _financeTile('هزینه‌ها و درآمدها', 'گزارش گردش مالی', Icons.swap_horiz, green),
    _financeTile('تنظیمات ساختمان', 'اطلاعات و دسترسی‌ها', Icons.settings, Colors.purple),
    _financeTile('دعوت ساکنان', 'افزودن اعضای ساختمان', Icons.person_add_alt_1, Colors.teal),
    const Padding(padding: EdgeInsets.all(12), child: Text('نسخه آغازین رابط کاربری — اطلاعات این نسخه آزمایشی و محلی هستند.', style: TextStyle(color: Colors.black54, fontSize: 12))),
  ]);

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }
}
