import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pie_chart/pie_chart.dart' as pie_chart;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'tax_data_manager.dart';
import 'select_income_type_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? selectedCategory;
  Map<String, double> detailMap = {};
  int? touchedIndex;

  Future<void> _loadDetailForCategory(String category) async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, double> details = {};
    switch (category) {
      case 'ส่วนตัว/ครอบครัว':
        details = {
          'ตนเอง': _getDouble(prefs, 'personal_family_self'),
          'คู่สมรส': _getDouble(prefs, 'personal_family_spouse'),
          'บุตร': _getDouble(prefs, 'personal_family_child'),
          'พ่อแม่': _getDouble(prefs, 'personal_family_parent'),
        };
        break;
      case 'ประกัน/การลงทุน':
        details = {
          'ประกันชีวิต': _getDouble(prefs, 'guarantee_lifeInsurance'),
          'ประกันสุขภาพ': _getDouble(prefs, 'guarantee_healthInsurance'),
          'ประกันสุขภาพพ่อแม่': _getDouble(prefs, 'guarantee_parentHealthInsurance'),
          'ประกันบำนาญ': _getDouble(prefs, 'guarantee_pensionInsurance'),
          'ประกันสังคม': _getDouble(prefs, 'guarantee_socialSecurity'),
          'กองทุนสำรองเลี้ยงชีพ': _getDouble(prefs, 'guarantee_pvd'),
          'RMF': _getDouble(prefs, 'guarantee_rmf'),
          'SSF': _getDouble(prefs, 'guarantee_ssf'),
          'กอช.': _getDouble(prefs, 'guarantee_gorSov'),
          'Thai ESG': _getDouble(prefs, 'guarantee_thaiESG'),
        };
        break;
      case 'บริจาค':
        details = {
          'บริจาคทั่วไป': _getDouble(prefs, 'donation_general'),
          'e-Donation': _getDouble(prefs, 'donation_edonation'),
          'พรรคการเมือง': _getDouble(prefs, 'donation_political'),
        };
        break;
      case 'กระตุ้นเศรษฐกิจ':
        details = {
          'Easy E-Receipt': _getDouble(prefs, 'stimulus_easyEReceipt'),
          'ดอกเบี้ยบ้าน': _getDouble(prefs, 'stimulus_homeInterest'),
          'สร้างบ้านใหม่': _getDouble(prefs, 'stimulus_newHomeConstruction'),
          'ซ่อมบ้านน้ำท่วม': _getDouble(prefs, 'stimulus_floodHomeRepair'),
          'ซ่อมรถน้ำท่วม': _getDouble(prefs, 'stimulus_floodCarRepair'),
        };
        break;
    }
    setState(() {
      detailMap = details;
    });
  }

  double _getDouble(SharedPreferences prefs, String key) {
    final value = prefs.get(key);
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      final cleaned = value.replaceAll(',', '').trim();
      if (cleaned.isEmpty) return 0.0;
      return double.tryParse(cleaned) ?? 0.0;
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TaxDataManager>(
      builder: (context, dataManager, child) {
        final summaryData = dataManager.summaryData;
        final hasData = summaryData.grossIncome > 0;
        return Scaffold(
          appBar: _buildAppBar(),
          backgroundColor: const Color(0xFFF9F9F7),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.ondemand_video),
                      label: Text('Watch Introduction Video', style: GoogleFonts.sarabun(fontWeight: FontWeight.bold, fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF356859),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () async {
                        final url = Uri.parse('https://youtu.be/tJx0wmv6lg4?si=J1AZlWobWSeeA6Ps');
                        if (await canLaunchUrl(url)) {
                          await launchUrl(url, mode: LaunchMode.externalApplication);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  _dashboardCard(summaryData, hasData),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: Text('Dashboard', style: GoogleFonts.sarabun(fontWeight: FontWeight.bold, color: Colors.white)),
      backgroundColor: const Color(0xFF356859),
      centerTitle: true,
      elevation: 1,
    );
  }

  Widget _dashboardCard(TaxSummaryData data, bool hasData) {
    final format = NumberFormat("#,##0.00", "en_US");
    final Map<String, double> pieMap = data.pieDataMap;
    final List<_DeductionItem> items = [
      _DeductionItem('Personal/Family', Icons.family_restroom, hasData ? (pieMap['ส่วนตัว/ครอบครัว'] ?? 0.0) : null),
      _DeductionItem('Insurance/Investment', Icons.security, hasData ? (pieMap['ประกัน/การลงทุน'] ?? 0.0) : null),
      _DeductionItem('Donation', Icons.volunteer_activism, hasData ? (pieMap['บริจาค'] ?? 0.0) : null),
      _DeductionItem('Economic Stimulus', Icons.trending_up, hasData ? (pieMap['กระตุ้นเศรษฐกิจ'] ?? 0.0) : null),
    ];
    final List<Color> colorList = [
      const Color(0xFF356859), // Deep Green
      const Color(0xFFB9E4C9), // Light Green
      const Color(0xFFFD5523), // Orange
      const Color(0xFF6A7FDB), // Blue
    ];
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Tax Summary
          Center(
            child: Text(
              'Tax Dashboard',
              style: GoogleFonts.sarabun(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF222222)),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 18),
          hasData
              ? Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _summaryBlock(Icons.attach_money, 'Gross Income', format.format(data.grossIncome), colorList[0]),
                        _summaryBlock(Icons.receipt, 'Net Income', format.format(data.netIncomeAfterStandardDeduction), colorList[3]),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _summaryBlock(Icons.content_cut, 'Deduction', format.format(data.totalDeduction), colorList[2]),
                        _summaryBlock(Icons.receipt_long, 'Tax Payable', format.format(data.taxPayable), data.taxPayable > 0 ? const Color(0xFFE57373) : colorList[3]),
                      ],
                    ),
                  ],
                )
              : Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _skeletonBlock('Gross Income'),
                        _skeletonBlock('Net Income'),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _skeletonBlock('Deduction'),
                        _skeletonBlock('Tax Payable'),
                      ],
                    ),
                  ],
                ),
          const SizedBox(height: 28),
          // Deduction Breakdown + Pie Chart + Legend
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Deduction Details', style: GoogleFonts.sarabun(fontSize: 17, fontWeight: FontWeight.bold, color: const Color(0xFF222222))),
                const SizedBox(height: 10),
                // Pie Chart
                Center(
                  child: hasData && data.pieDataMap.isNotEmpty
                      ? SizedBox(
                          width: 180,
                          height: 180,
                          child: PieChart(
                            PieChartData(
                              pieTouchData: PieTouchData(
                                touchCallback: (FlTouchEvent event, pieTouchResponse) {
                                  setState(() {
                                    if (!event.isInterestedForInteractions || pieTouchResponse == null || pieTouchResponse.touchedSection == null) {
                                      touchedIndex = -1;
                                      return;
                                    }
                                    touchedIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                                  });
                                },
                              ),
                              sections: List.generate(data.pieDataMap.length, (i) {
                                final isTouched = i == touchedIndex;
                                final fontSize = isTouched ? 18.0 : 16.0;
                                final radius = isTouched ? 70.0 : 60.0;
                                final entry = data.pieDataMap.entries.elementAt(i);
                                final total = data.pieDataMap.values.reduce((a, b) => a + b);
                                final percentage = total > 0 ? (entry.value * 100 / total) : 0;
                                return PieChartSectionData(
                                  color: colorList[i % colorList.length],
                                  value: entry.value,
                                  title: '${percentage.toStringAsFixed(1)}%',
                                  radius: radius,
                                  titleStyle: GoogleFonts.sarabun(fontSize: fontSize, fontWeight: FontWeight.bold, color: Colors.white),
                                );
                              }),
                              sectionsSpace: 2,
                              centerSpaceRadius: 40,
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: Color(0xFF356859).withOpacity(0.08),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.pie_chart, size: 64, color: Color(0xFF356859)),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No chart data yet',
                              style: GoogleFonts.sarabun(fontSize: 16, color: Color(0xFF356859), fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Please enter income and deduction data\nto view chart proportions.',
                              style: GoogleFonts.sarabun(fontSize: 14, color: Colors.grey),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 12),
                // Legend
                if (hasData && data.pieDataMap.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Wrap(
                      alignment: WrapAlignment.start,
                      spacing: 18,
                      runSpacing: 8,
                      children: List.generate(data.pieDataMap.length, (i) {
                        final entry = data.pieDataMap.entries.elementAt(i);
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: colorList[i % colorList.length],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(items[i].label, style: GoogleFonts.sarabun(fontSize: 15, color: const Color(0xFF222222))),
                          ],
                        );
                      }),
                    ),
                  ),
                ...items.map((item) => _deductionListTile(item)).toList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryBlock(IconData icon, String label, String value, Color color) {
    return Column(
      children: [
        CircleAvatar(
          backgroundColor: color.withOpacity(0.10),
          radius: 28,
          child: Icon(icon, color: color, size: 32),
        ),
        const SizedBox(height: 10),
        Text(label, style: GoogleFonts.sarabun(fontSize: 15, color: const Color(0xFF222222))),
        const SizedBox(height: 4),
        Text(value, style: GoogleFonts.sarabun(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  Widget _skeletonBlock(String label) {
    // Map label to icon and vivid theme color
    IconData icon;
    Color iconColor;
    Color bgColor;
    switch (label) {
      case 'Gross Income':
        icon = Icons.attach_money;
        iconColor = const Color(0xFF356859); // Deep Green
        bgColor = const Color(0xFF356859).withOpacity(0.13);
        break;
      case 'Net Income':
        icon = Icons.receipt;
        iconColor = const Color(0xFF6A7FDB); // Blue
        bgColor = const Color(0xFF6A7FDB).withOpacity(0.13);
        break;
      case 'Deduction':
        icon = Icons.content_cut;
        iconColor = const Color(0xFFFD5523); // Orange
        bgColor = const Color(0xFFFD5523).withOpacity(0.13);
        break;
      case 'Tax Payable':
        icon = Icons.receipt_long;
        iconColor = const Color(0xFFE57373); // Red for tax
        bgColor = const Color(0xFFE57373).withOpacity(0.13);
        break;
      default:
        icon = Icons.hourglass_empty;
        iconColor = const Color(0xFFB9E4C9);
        bgColor = const Color(0xFFB9E4C9).withOpacity(0.13);
    }
    return Column(
      children: [
        CircleAvatar(
          backgroundColor: bgColor,
          radius: 28,
          child: Icon(icon, color: iconColor, size: 32),
        ),
        const SizedBox(height: 10),
        Text(label, style: GoogleFonts.sarabun(fontSize: 15, color: iconColor)),
      ],
    );
  }

  Widget _deductionListTile(_DeductionItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFF356859).withOpacity(0.10),
            child: Icon(item.icon, color: const Color(0xFF356859)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(item.label, style: GoogleFonts.sarabun(fontSize: 16, color: const Color(0xFF222222))),
          ),
          if (item.value != null)
            Text(NumberFormat("#,##0.00").format(item.value), style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF356859))),
        ],
      ),
    );
  }
}

class _DeductionItem {
  final String label;
  final IconData icon;
  final double? value;
  _DeductionItem(this.label, this.icon, this.value);
}