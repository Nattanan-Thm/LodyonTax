import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DonationDetails {
  final double generalDonationAmount;
  final bool generalChecked;
  final double edonationAmount;
  final bool edonationChecked;
  final double politicalDonationAmount;
  final bool politicalChecked;
  final double totalDeduct;

  DonationDetails({
    this.generalDonationAmount = 0.0,
    this.generalChecked = false,
    this.edonationAmount = 0.0,
    this.edonationChecked = false,
    this.politicalDonationAmount = 0.0,
    this.politicalChecked = false,
    this.totalDeduct = 0.0,
  });
}

class DonationPage extends StatefulWidget {
  // รับค่า incomeAfterExpenses จาก DeductionPage เพื่อใช้เป็นฐานคำนวณเพดาน
  final double incomeAfterExpenses;
  final DonationDetails? initialDetails;

  const DonationPage({super.key, required this.incomeAfterExpenses, this.initialDetails});

  @override
  State<DonationPage> createState() => _DonationPageState();
}

class _DonationPageState extends State<DonationPage> {
  final _generalController = TextEditingController();
  final _edonationController = TextEditingController();
  final _politicalController = TextEditingController();

  bool generalChecked = false;
  bool edonationChecked = false;
  bool politicalChecked = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialDetails != null) {
      _generalController.text = widget.initialDetails!.generalDonationAmount > 0 ? widget.initialDetails!.generalDonationAmount.toString() : '';
      _edonationController.text = widget.initialDetails!.edonationAmount > 0 ? widget.initialDetails!.edonationAmount.toString() : '';
      _politicalController.text = widget.initialDetails!.politicalDonationAmount > 0 ? widget.initialDetails!.politicalDonationAmount.toString() : '';
      generalChecked = widget.initialDetails!.generalChecked;
      edonationChecked = widget.initialDetails!.edonationChecked;
      politicalChecked = widget.initialDetails!.politicalChecked;
    } else {
      _loadSavedDonationData();
    }
  }

  Future<void> _loadSavedDonationData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _generalController.text = prefs.getString('donation_general') ?? '';
      _edonationController.text = prefs.getString('donation_edonation') ?? '';
      _politicalController.text = prefs.getString('donation_political') ?? '';
      generalChecked = prefs.getBool('donation_general_checked') ?? false;
      edonationChecked = prefs.getBool('donation_edonation_checked') ?? false;
      politicalChecked = prefs.getBool('donation_political_checked') ?? false;
    });
  }

  Future<void> _saveDonationData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('donation_general', _generalController.text);
    await prefs.setString('donation_edonation', _edonationController.text);
    await prefs.setString('donation_political', _politicalController.text);
    await prefs.setBool('donation_general_checked', generalChecked);
    await prefs.setBool('donation_edonation_checked', edonationChecked);
    await prefs.setBool('donation_political_checked', politicalChecked);
  }

  Future<void> _resetDonationData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('donation_general');
    await prefs.remove('donation_edonation');
    await prefs.remove('donation_political');
    await prefs.remove('donation_general_checked');
    await prefs.remove('donation_edonation_checked');
    await prefs.remove('donation_political_checked');
    setState(() {
      _generalController.clear();
      _edonationController.clear();
      _politicalController.clear();
      generalChecked = false;
      edonationChecked = false;
      politicalChecked = false;
    });
  }

  // เงินได้หลังหักค่าใช้จ่าย ใช้เป็นฐานในการคำนวณเพดาน 10% สำหรับเงินบริจาคทั่วไปและ e-Donation
  double get incomeBaseForDonationDeduct => widget.incomeAfterExpenses;

  double get generalDonationAmount =>
      double.tryParse(_generalController.text) ?? 0.0;
  double get edonationAmount =>
      double.tryParse(_edonationController.text) ?? 0.0;
  double get politicalDonationAmount =>
      double.tryParse(_politicalController.text) ?? 0.0;

  // คำนวณค่าลดหย่อนจริงของแต่ละประเภท (ยังไม่หักเพดาน)
  double get _rawGeneralDeduct {
    if (!generalChecked || generalDonationAmount <= 0) return 0.0;
    return generalDonationAmount;
  }

  double get _rawEdonationDeduct {
    if (!edonationChecked || edonationAmount <= 0) return 0.0;
    // e-Donation ลดหย่อนได้ 2 เท่า
    return edonationAmount * 2;
  }

  // คำนวณค่าลดหย่อนพรรคการเมือง (มีเพดานของตัวเอง)
  double get politicalDeduct {
    if (!politicalChecked || politicalDonationAmount <= 0) return 0.0;
    // บริจาคพรรคการเมือง ลดหย่อนได้ไม่เกิน 10,000 บาท
    return politicalDonationAmount.clamp(0, 10000.0);
  }

  // คำนวณยอดลดหย่อนรวมของบริจาคทั่วไปและ e-Donation ก่อนที่จะถูกจำกัดด้วยเพดาน 10%
  // (นำยอดลดหย่อน 2 เท่าของ e-Donation มารวมกับยอดลดหย่อนทั่วไป)
  double get _totalCombinedRawDeduct => _rawGeneralDeduct + _rawEdonationDeduct;

  // เพดานรวมสำหรับบริจาคทั่วไปและ e-Donation (10% ของเงินได้หลังหักค่าใช้จ่าย)
  double get _combinedDonationCap => incomeBaseForDonationDeduct * 0.1;

  // ค่าลดหย่อนจริงสำหรับบริจาคทั่วไปและ e-Donation ที่ถูกจำกัดด้วยเพดานรวม
  double get finalGeneralAndEdonationDeduct {
    return _totalCombinedRawDeduct.clamp(0, _combinedDonationCap);
  }

  // ค่าลดหย่อนบริจาคทั้งหมดที่นำไปใช้ได้จริง
  double get totalDeduct {
    return finalGeneralAndEdonationDeduct + politicalDeduct;
  }

  String formatCurrency(double amount) {
    return NumberFormat("#,##0.00", "en_US").format(amount);
  }

  TableRow _buildSummaryRow(
    String type,
    double amount,
    double deduct, {
    bool isHeader = false,
  }) {
    final style = GoogleFonts.sarabun(
      fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
      fontSize: isHeader ? 14 : 13,
    );
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(type, style: style),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            isHeader ? 'ยอดบริจาค' : formatCurrency(amount),
            style: style,
            textAlign: TextAlign.right, // จัดขวาเพื่อความสวยงามของตัวเลข
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            isHeader ? 'ยอดลดหย่อนที่ได้' : formatCurrency(deduct),
            style: style,
            textAlign: TextAlign.right, // จัดขวาเพื่อความสวยงามของตัวเลข
          ),
        ),
      ],
    );
  }

  void _validateAndSave() async {
    if (politicalDonationAmount > 10000 && politicalChecked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'บริจาคพรรคการเมืองลดหย่อนได้สูงสุด 10,000 บาท ระบบจะคำนวณให้ตามนั้น',
            style: GoogleFonts.sarabun(),
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 3),
        ),
      );
    }
    await _saveDonationData();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('บันทึกข้อมูลเรียบร้อยแล้ว', style: GoogleFonts.sarabun()),
        backgroundColor: Colors.grey.shade900,
        duration: const Duration(seconds: 1),
      ),
    );
    Future.delayed(const Duration(seconds: 1), () {
      Navigator.pop(context, DonationDetails(
        generalDonationAmount: generalDonationAmount,
        generalChecked: generalChecked,
        edonationAmount: edonationAmount,
        edonationChecked: edonationChecked,
        politicalDonationAmount: politicalDonationAmount,
        politicalChecked: politicalChecked,
        totalDeduct: totalDeduct,
      ));
    });
  }

  @override
  void dispose() {
    _generalController.dispose();
    _edonationController.dispose();
    _politicalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final appBarHeight = screenHeight * 0.1;

    return Scaffold(
      backgroundColor: const Color(0xFF356859),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(appBarHeight),
        child: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: Row(
            children: [
              const Icon(Icons.volunteer_activism, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Text(
                'Donation',
                style: GoogleFonts.sarabun(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Net Income After Expenses (Calculation Base): ${formatCurrency(widget.incomeAfterExpenses)} Baht',
                        style: GoogleFonts.sarabun(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueGrey,
                        ),
                      ),
                      Text(
                        '(Combined cap for General/e-Donation: ${formatCurrency(_combinedDonationCap)} Baht)',
                        style: GoogleFonts.sarabun(
                          fontSize: 14,
                          color: Colors.blueGrey.shade600,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildDonationInputWithCheckbox(
                        checked: generalChecked,
                        onChanged: (v) =>
                            setState(() => generalChecked = v ?? false),
                        label: 'General Donation',
                        hint:
                            'Deductible as actual (combined with e-Donation not exceeding 10% of net income after expenses)',
                        controller: _generalController,
                      ),
                      const SizedBox(height: 16),
                      _buildDonationInputWithCheckbox(
                        checked: edonationChecked,
                        onChanged: (v) =>
                            setState(() => edonationChecked = v ?? false),
                        label:
                            'e-Donation (for education, sports, social development, etc.)',
                        hint:
                            'Deductible at 2x (combined with general donation not exceeding 10% of net income after expenses)',
                        controller: _edonationController,
                      ),
                      const SizedBox(height: 16),
                      _buildDonationInputWithCheckbox(
                        checked: politicalChecked,
                        onChanged: (v) =>
                            setState(() => politicalChecked = v ?? false),
                        label: 'Political Party Donation',
                        hint: 'Deductible up to 10,000 Baht',
                        controller: _politicalController,
                      ),
                      const SizedBox(height: 30),
                      Text(
                        'Donation Deduction Summary',
                        style: GoogleFonts.sarabun(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Table(
                        columnWidths: const {
                          0: FlexColumnWidth(2.5),
                          1: FlexColumnWidth(2),
                          2: FlexColumnWidth(2),
                        },
                        children: [
                          _buildSummaryRow('Type', 0.0, 0.0, isHeader: true),
                          _buildSummaryRow(
                              'General Donation (Entered Amount)',
                              generalDonationAmount,
                              _rawGeneralDeduct),
                          _buildSummaryRow(
                              'e-Donation (Entered Amount x 2)',
                              edonationAmount,
                              _rawEdonationDeduct),
                          _buildSummaryRow(
                              'Combined General/e-Donation (After Cap)',
                              generalDonationAmount + edonationAmount,
                              finalGeneralAndEdonationDeduct),
                          _buildSummaryRow('Political Party',
                              politicalDonationAmount, politicalDeduct),
                        ],
                      ),
                      const SizedBox(height: 40),
                      
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 8,
                offset: const Offset(0, -4),
              )
            ]),
        padding: EdgeInsets.fromLTRB(32, 16, 32, MediaQuery.of(context).padding.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Deduction:',
                  style: GoogleFonts.sarabun(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${NumberFormat("#,##0.00").format(totalDeduct)} Baht',
                  style: GoogleFonts.sarabun(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF356859),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  label: Text(
                    "Back",
                    style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black54,
                    elevation: 1,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey[300]!)),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _validateAndSave,
                  label: Text(
                    "Save",
                    style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF356859),
                    foregroundColor: Colors.white,
                    elevation: 2,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonationInputWithCheckbox({
    required bool checked,
    required ValueChanged<bool?> onChanged,
    required String label,
    required String hint,
    required TextEditingController controller,
  }) {
    final hasValue = (double.tryParse(controller.text) ?? 0.0) > 0;
    final isEnabled = checked;
    final textColor =
        isEnabled && hasValue ? Colors.black87 : Colors.grey.shade600;
    final bgColor = Colors.grey.shade100; // Use a light grey for filled background
    final fontSize = isEnabled && hasValue ? 16.0 : 14.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Checkbox(
              value: checked,
              onChanged: onChanged,
              activeColor: const Color(0xFF356859),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.sarabun(
                      fontWeight: FontWeight.w600,
                      color: textColor,
                      fontSize: fontSize,
                    ),
                  ),
                  Text(
                    hint,
                    style: GoogleFonts.sarabun(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          enabled: checked,
          onChanged: (_) => setState(() {}),
          style: GoogleFonts.sarabun(fontSize: 16, color: Colors.black87),
          decoration: InputDecoration(
            filled: checked, // Only fill if checkbox is checked
            fillColor: bgColor,
            border: const OutlineInputBorder(),
            hintText: 'Enter amount (Baht)',
            hintStyle: GoogleFonts.sarabun(color: Colors.grey),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
        ),
      ],
    );
  }
}