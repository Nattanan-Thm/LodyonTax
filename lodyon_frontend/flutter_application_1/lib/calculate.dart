// calculate.dart (TaxCalculationPage)
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Import for Google Fonts
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'tax_data_manager.dart';
import 'select_income_type_page.dart';

class TaxCalculationPage extends StatefulWidget {
  // Static notifier to signal when tax data has been updated.
  // Any part of the app can listen to this to know when to refresh.
  static final ValueNotifier<bool> taxDataUpdated = ValueNotifier(false);

  final double
      totalIncome; // รับค่าเงินได้พึงประเมินหลังหักค่าใช้จ่าย (จากหน้า EmployeeIncomePage)

  const TaxCalculationPage({Key? key, this.totalIncome = 0.0}) : super(key: key);

  @override
  State<TaxCalculationPage> createState() => _TaxCalculationPageState();
}

class _TaxCalculationPageState extends State<TaxCalculationPage> {
  String? taxResult;

  @override
  void initState() {
    super.initState();
    // Calculate and save tax as soon as the page loads, and when it might be displayed for the first time.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _calculateAndShowTax();
    });
  }

  @override
  void didUpdateWidget(TaxCalculationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If the income passed to this widget changes, it means the user has updated
    // their deductions. Recalculate the tax with the new net income.
    if (widget.totalIncome != oldWidget.totalIncome) {
      _calculateAndShowTax();
    }
  }

  // ตารางอัตราภาษีเงินได้บุคคลธรรมดาของไทย (ใช้ได้ทั้งฟรีแลนซ์และพนักงานประจำ)
  static double _calculateTax(double income) {
    if (income <= 150000) return 0; // ยกเว้น
    if (income <= 300000) return (income - 150000) * 0.05;
    if (income <= 500000) return 7500 + (income - 300000) * 0.10;
    if (income <= 750000) return 27500 + (income - 500000) * 0.15;
    if (income <= 1000000) return 65000 + (income - 750000) * 0.20;
    if (income <= 2000000) return 115000 + (income - 1000000) * 0.25;
    if (income <= 5000000) return 365000 + (income - 2000000) * 0.30;
    return 1265000 + (income - 5000000) * 0.35;
  }

  Future<void> _clearDeductionData() async {
    final prefs = await SharedPreferences.getInstance();
    final keysToClear = [
      // Donation
      'donation_general', 'donation_edonation', 'donation_political',
      'donation_general_checked', 'donation_edonation_checked', 'donation_political_checked',
      // Stimulus
      'stimulus_easyEReceipt', 'stimulus_homeInterest', 'stimulus_newHomeConstruction',
      'stimulus_floodHomeRepair', 'stimulus_floodCarRepair',
      // Guarantee
      'guarantee_lifeInsurance', 'guarantee_healthInsurance', 'guarantee_parentHealthInsurance',
      'guarantee_pensionInsurance', 'guarantee_socialSecurity', 'guarantee_pvd',
      'guarantee_rmf', 'guarantee_ssf', 'guarantee_gorSov', 'guarantee_thaiESG',
    ];

    for (String key in keysToClear) {
      if (await prefs.containsKey(key)) {
        await prefs.remove(key);
      }
    }
  }

  void _calculateAndShowTax() async {
    // Get the latest, correct net taxable income from our central data manager
    final dataManager = Provider.of<TaxDataManager>(context, listen: false);
    final netTaxableIncome = dataManager.summaryData.netTaxableIncome;

    double taxAmount = _calculateTax(netTaxableIncome);

    // Save the calculated tax to SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('taxPayable', taxAmount);
    // โหลดข้อมูลใหม่ทันทีหลังคำนวณภาษี
    if (mounted) {
      try {
        Provider.of<TaxDataManager>(context, listen: false).loadData();
      } catch (e) {
        // เงียบไว้ถ้า context ไม่มี Provider (เช่นทดสอบแยกหน้า)
      }
    }

    // Notify listeners (like HomePage) that new data is available.
    // We toggle the boolean value to ensure the listener always fires.
    TaxCalculationPage.taxDataUpdated.value = !TaxCalculationPage.taxDataUpdated.value;

    // DO NOT clear data here anymore. It will be cleared in dispose().

    String message;
    if (taxAmount > 0) {
      message = "Tax Payable:\n${_formatCurrency(taxAmount)} Baht";
    } else {
      message =
          "Tax Payable: 0.00 Baht\n(You may receive a refund from withholding tax)";
    }

    setState(() {
      taxResult = message;
    });
  }

  @override
  void dispose() {
    // _clearDeductionData(); // DO NOT CLEAR DATA HERE. It prevents HomePage from showing the result.
    // The data should be cleared only when a new calculation cycle starts (e.g., when entering a new income).
    super.dispose();
  }

  // Function to format currency
  String _formatCurrency(double amount) {
    return NumberFormat("#,##0.00").format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TaxDataManager>(
      builder: (context, dataManager, child) {
        final summary = dataManager.summaryData;
        final screenHeight = MediaQuery.of(context).size.height;
        final appBarHeight = screenHeight * 0.10;

        return Column( // Directly return the content Column
          children: [
            // The top blue header (AppBar equivalent)
            Container(
              width: double.infinity,
              height: appBarHeight,
              padding: const EdgeInsets.only(top: 30, bottom: 10, left: 24, right: 24),
              alignment: Alignment.bottomLeft,
              decoration: const BoxDecoration(
                color: Color(0xFF356859),
              ),
              child: Text(
                'Tax Calculation Result',
                style: GoogleFonts.sarabun(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                color: const Color(0xFFF4F6F8),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildResultCard(summary),
                      const SizedBox(height: 24),
                      _buildActionButtons(context),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildResultCard(TaxSummaryData summary) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        children: [
          _buildSummaryRowWithIcon(
            Icons.account_balance_wallet,
            'Net Taxable Income (Remaining for Tax Calculation)',
            summary.netTaxableIncome,
          ),
          const SizedBox(height: 12),
          _buildSummaryRowWithIcon(
            Icons.local_offer,
            'Total Deduction',
            summary.totalDeduction,
          ),
          const Divider(height: 32),
          if (taxResult != null)
            _buildTaxResultWithInfo(summary),
        ],
      ),
    );
  }

  Widget _buildTaxResultWithInfo(TaxSummaryData summary) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(Icons.receipt_long, color: Color(0xFF356859), size: 28),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            taxResult!.replaceAll('ภาษีที่ต้องชำระ:', '').trim(),
            style: GoogleFonts.sarabun(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF356859),
            ),
            textAlign: TextAlign.center,
            softWrap: true,
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.info_outline, size: 28, color: Color(0xFF356859)),
          tooltip: 'View calculation details',
          onPressed: () {
            showModalBottomSheet(
              context: context,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              backgroundColor: const Color(0xFFF9F9F7),
              isScrollControlled: true,
              builder: (_) => _TaxDetailSheet(summary: summary),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSummaryRowWithIcon(IconData icon, String label, double? value, {bool isTaxResult = false}) {
    final valueStyle = GoogleFonts.sarabun(
      fontSize: isTaxResult ? 22 : 18,
      fontWeight: FontWeight.bold,
      color: isTaxResult ? Color(0xFF356859) : Colors.black87,
    );
    final labelStyle = GoogleFonts.sarabun(
      fontSize: isTaxResult ? 20 : 16,
      color: isTaxResult ? Color(0xFF356859) : Colors.black54,
      fontWeight: isTaxResult ? FontWeight.bold : FontWeight.normal,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                flex: 3,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: isTaxResult ? Color(0xFF356859) : Colors.grey[600], size: isTaxResult ? 28 : 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        style: labelStyle,
                        softWrap: true,
                        overflow: TextOverflow.visible,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 2,
                child: value != null
                    ? Text(
                        '${_formatCurrency(value)} Baht',
                        style: valueStyle,
                        textAlign: TextAlign.right,
                        softWrap: true,
                        overflow: TextOverflow.visible,
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.refresh),
          label: Text('Start Over', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.bold)),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.redAccent,
            side: const BorderSide(color: Colors.redAccent, width: 1.5),
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () async {
            final prefs = await SharedPreferences.getInstance();
            // Only remove tax/form-related keys, not authentication/session keys
            final keysToRemove = [
              // Income and deduction keys (add more as needed)
              'grossIncome',
              'netIncomeAfterStandardDeduction',
              'totalDeduction',
              'taxPayable',
              'personalFamilyDeductionTotal',
              'guaranteeDeductionTotal',
              'donationDeductionTotal',
              'stimulusDeductionTotal',
              // Donation
              'donation_general', 'donation_edonation', 'donation_political',
              'donation_general_checked', 'donation_edonation_checked', 'donation_political_checked',
              // Stimulus
              'stimulus_easyEReceipt', 'stimulus_homeInterest', 'stimulus_newHomeConstruction',
              'stimulus_floodHomeRepair', 'stimulus_floodCarRepair',
              // Guarantee
              'guarantee_lifeInsurance', 'guarantee_healthInsurance', 'guarantee_parentHealthInsurance',
              'guarantee_pensionInsurance', 'guarantee_socialSecurity', 'guarantee_pvd',
              'guarantee_rmf', 'guarantee_ssf', 'guarantee_gorSov', 'guarantee_thaiESG',
              // Add any other tax/form keys here
            ];
            for (final key in keysToRemove) {
              if (prefs.containsKey(key)) {
                await prefs.remove(key);
              }
            }
            if (context.mounted) {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const SelectIncomeTypePage()),
                (route) => false,
              );
            }
          },
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String label, double value, {bool isHighlighted = false}) {
    final valueStyle = GoogleFonts.sarabun(
      fontSize: isHighlighted ? 20 : 18,
      fontWeight: FontWeight.bold,
      color: isHighlighted ? const Color(0xFF356859) : Colors.black87,
    );
    final labelStyle = GoogleFonts.sarabun(
      fontSize: 16,
      color: Colors.black54,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: labelStyle,
              softWrap: true,
              overflow: TextOverflow.visible,
            ),
          ),
          Text('${_formatCurrency(value)} บาท', style: valueStyle),
        ],
      ),
    );
  }
}

class _TaxDetailSheet extends StatelessWidget {
  final TaxSummaryData summary;
  const _TaxDetailSheet({required this.summary});

  static const Color primaryColor = Color(0xFF5E8C6A);
  static const Color secondaryColor = Color(0xFFEAF1E9);
  static const Color backgroundColor = Color(0xFFF9F9F7);
  static const Color textColor = Color(0xFF3D5A4C);

  List<_TaxStep> _calculateTaxSteps(double income) {
    final steps = <_TaxStep>[];
    final brackets = [
      [0, 150000, 0.0],
      [150000, 300000, 0.05],
      [300000, 500000, 0.10],
      [500000, 750000, 0.15],
      [750000, 1000000, 0.20],
      [1000000, 2000000, 0.25],
      [2000000, 5000000, 0.30],
      [5000000, double.infinity, 0.35],
    ];
    for (final b in brackets) {
      final start = b[0] as double;
      final end = b[1] as double;
      final rate = b[2] as double;
      if (income > start) {
        final taxable = (income > end ? end : income) - start;
        if (taxable > 0) {
          final t = taxable * rate;
          steps.add(_TaxStep(start, end, rate, taxable, t));
        }
      }
    }
    return steps;
  }

  String _format(double n) => NumberFormat("#,##0.00").format(n);

  @override
  Widget build(BuildContext context) {
    final steps = _calculateTaxSteps(summary.netTaxableIncome);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
      child: SingleChildScrollView(
        child: Card(
          color: backgroundColor,
          margin: const EdgeInsets.all(0),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: secondaryColor,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Center(
                  child: Text('Tax Calculation Details',
                      style: GoogleFonts.sarabun(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor)),
                ),
                const SizedBox(height: 18),
                _sectionHeader('1. Income'),
                _detailRow('Total Income', _format(summary.grossIncome)),
                _detailRow('Income after Standard Deduction', _format(summary.netIncomeAfterStandardDeduction)),
                const SizedBox(height: 10),
                _sectionHeader('2. Deductions'),
                ...summary.pieDataMap.entries.map((e) => _detailRow(e.key, _format(e.value))),
                _detailRow('Total Deduction', _format(summary.totalDeduction)),
                const SizedBox(height: 10),
                _sectionHeader('3. Net Taxable Income (for Tax Calculation)'),
                _detailRow('Net Taxable Income', _format(summary.netTaxableIncome)),
                const SizedBox(height: 10),
                _sectionHeader('4. Stepwise Tax Calculation'),
                ...steps.map((s) => _detailRow(
                  'Range ${_format(s.start+1)} - ${_format(s.end)} (${(s.rate*100).toStringAsFixed(0)}%)',
                  '${_format(s.taxable)} × ${(s.rate*100).toStringAsFixed(0)}% = ${_format(s.tax)}'
                )),
                const Divider(height: 32, thickness: 1, color: secondaryColor),
                _detailRow('Tax Payable', _format(summary.taxPayable), highlight: true),
                const SizedBox(height: 18),
                Center(
                  child: Text('Note: This calculation is an estimate.',
                    style: GoogleFonts.sarabun(fontSize: 12, color: textColor.withOpacity(0.6))),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4, top: 8),
      child: Text(
        text,
        style: GoogleFonts.sarabun(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: primaryColor,
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: GoogleFonts.sarabun(fontSize: 15, color: highlight ? primaryColor : textColor, fontWeight: highlight ? FontWeight.bold : FontWeight.normal))),
          Text(value, style: GoogleFonts.sarabun(fontSize: 15, color: highlight ? primaryColor : textColor, fontWeight: highlight ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}

class _TaxStep {
  final double start;
  final double end;
  final double rate;
  final double taxable;
  final double tax;
  _TaxStep(this.start, this.end, this.rate, this.taxable, this.tax);
}