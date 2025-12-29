// main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'tax_data_manager.dart';

// Import your pages
import 'welcome.dart';
import 'document.dart';
import 'select_income_type_page.dart';
import 'profile.dart';
import 'deduction_page.dart';
import 'ProactiveFinancialPlanningPage.dart'; // AiRecommendationPage is no longer used in nav
import 'calculate.dart'; // หน้าคำนวณภาษี (TaxCalculationPage)
import 'home_page.dart'; // Import the new HomePage

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  runApp(
    ChangeNotifierProvider(
      create: (context) => TaxDataManager(),
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LodyonTax',
      theme: ThemeData(
        textTheme: GoogleFonts.sarabunTextTheme(),
        primarySwatch: Colors.blue,
      ),
      initialRoute: '/welcome', // Reverted to welcome screen
      routes: {
        '/welcome': (context) => Welcome(),
        '/home': (context) => const MainNavigation(),
      },
    );
  }
}

class MainNavigation extends StatefulWidget {
  final int initialIndex;
  final double? incomeFromPreviousPage; // เพิ่มตัวแปรเพื่อรับค่ารายได้

  const MainNavigation({
    Key? key, 
    this.initialIndex = 0,
    this.incomeFromPreviousPage, // เพิ่มใน constructor
  }) : super(key: key);

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  late double _netIncomeForTax;
  bool _showTaxResult = false;
  double? _netIncomeFromDeduction;

  final List<GlobalKey<NavigatorState>> _navigatorKeys = List.generate(
    5,
    (_) => GlobalKey<NavigatorState>(),
  );

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    _netIncomeFromDeduction = widget.incomeFromPreviousPage;
    // If income is passed, it means we came from employee/freelancer page,
    // so we should show the DeductionPage.
    // We don't need to set _showTaxResult here.
  }

  void _onItemTapped(int index) {
    if (_selectedIndex == index) {
      _navigatorKeys[index].currentState?.popUntil((route) => route.isFirst);
    } else {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  // Callback from DeductionPage when tax calculation is triggered
  void _onNavigateFromDeduction(double netIncome) {
    setState(() {
      _netIncomeFromDeduction = netIncome;
      _showTaxResult = true;
      _selectedIndex = 1;
    });
  }

  // Callback from SelectIncomeTypePage to initiate the deduction process
  void _goToDeduction(double initialIncomeForDeduction) {
    setState(() {
      _netIncomeFromDeduction = initialIncomeForDeduction;
      _showTaxResult = false;
      _selectedIndex = 0;
    });
    _navigatorKeys[0].currentState?.popUntil((route) => route.isFirst);
  }

  // List of page builders, original order, with HomePage in the center
  List<Widget Function()> get _pages => [
    () => DeductionPage( // 0: ลดหย่อนภาษี
          totalIncome: _netIncomeFromDeduction ?? 0.0,
          onSubmitNetIncome: _onNavigateFromDeduction,
        ),
    () => _showTaxResult // 1: คำนวณภาษี
        ? TaxCalculationPage(
            totalIncome: _netIncomeFromDeduction ?? 0.0,
          )
        : SelectIncomeTypePage(
            onStartDeduction: _goToDeduction,
          ),
    () => HomePage(), // 2: หน้าแรก (center button)
    () => const DocumentRecordPage(), // 3: อัปโหลดไฟล์
    () => ProfilePage(), // 4: โปรไฟล์
  ];

  Widget _buildOffstageNavigator(int index) {
    return Offstage(
      offstage: _selectedIndex != index,
      child: Navigator(
        key: _navigatorKeys[index],
        onGenerateRoute: (settings) {
          return MaterialPageRoute(builder: (context) => _pages[index]());
        },
      ),
    );
  }

  // Reverted to original Nav items with prominent center button
  List<BottomNavigationBarItem> get _navItems => [
    BottomNavigationBarItem(
      icon: Icon(Icons.book, size: _selectedIndex == 0 ? 28 : 24),
      label: 'Deduction',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.calculate, size: _selectedIndex == 1 ? 28 : 24),
      label: 'Tax Calculation',
    ),
    BottomNavigationBarItem(
      icon: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF356859), // deep green
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(10),
        child: const Icon(Icons.home, size: 40, color: Colors.white),
      ),
      label: '', // The center button has no label
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.note, size: _selectedIndex == 3 ? 28 : 24),
      label: 'Upload File',
    ),
    BottomNavigationBarItem(
      icon: _selectedIndex == 4 
        ? Container(
            padding: const EdgeInsets.all(2.0),
            decoration: BoxDecoration(
              color: Colors.grey[200], // light grey background
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, size: 24),
          )
        : const Icon(Icons.person, size: 24),
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        final isFirstRouteInCurrentTab =
            !await _navigatorKeys[_selectedIndex].currentState!.maybePop();
        return isFirstRouteInCurrentTab;
      },
      child: Scaffold(
        body: Stack(
          children: List.generate(
            _pages.length,
            (index) => _buildOffstageNavigator(index),
          ),
        ),
        bottomNavigationBar: BottomNavigationBar(
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF356859),
          unselectedItemColor: Colors.grey[600],
          currentIndex: _selectedIndex,
          type: BottomNavigationBarType.fixed,
          onTap: _onItemTapped,
          items: _navItems,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          selectedLabelStyle: GoogleFonts.sarabun(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: GoogleFonts.sarabun(fontWeight: FontWeight.normal, fontSize: 12),
        ),
      ),
    );
  }
}