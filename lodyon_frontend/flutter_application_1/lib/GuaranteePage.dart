import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart'; // Import for NumberFormat
import './user_profile_analyzer.dart'; // CORRECTED IMPORT PATH
import 'package:shared_preferences/shared_preferences.dart';

// We will now use the centralized model
// import 'user_profile_analyzer.dart'; // This might be needed depending on project structure, but the class is defined there.

// --- REMOVE LOCAL DATA MODEL ---
/*
class GuaranteeDetails {
  ...
}
*/

class GuaranteePage extends StatefulWidget {
  // รับค่าเหล่านี้มาจาก DeductionPage เพื่อใช้ในการคำนวณเพดานลดหย่อนบางประเภท
  final double currentTotalIncome; // เงินได้สุทธิหลังหักค่าใช้จ่าย (จากหน้าก่อนหน้า)
  final GuaranteeDetails? initialDetails;

  const GuaranteePage({
    super.key,
    this.currentTotalIncome = 0.0,
    this.initialDetails,
  });

  @override
  State<GuaranteePage> createState() => _GuaranteePageState();
}

class _GuaranteePageState extends State<GuaranteePage> {
  late GuaranteeDetails _details;

  // A map to hold all controllers for easier management
  final Map<String, TextEditingController> _controllers = {
    'lifeInsurance': TextEditingController(),
    'healthInsurance': TextEditingController(),
    'parentHealthInsurance': TextEditingController(),
    'pensionInsurance': TextEditingController(),
    'socialSecurity': TextEditingController(),
    'pvd': TextEditingController(),
    'rmf': TextEditingController(),
    'ssf': TextEditingController(),
    'gorSov': TextEditingController(),
    'thaiESG': TextEditingController(),
  };

  final List<bool> _isExpanded = List.filled(10, false);

  @override
  void initState() {
    super.initState();
    // Use initialDetails if provided, otherwise create a new instance
    _details = widget.initialDetails ?? GuaranteeDetails();
    
    // Set initial values for controllers from _details
    _controllers['lifeInsurance']!.text = _details.lifeInsurance.toCustomString();
    _controllers['healthInsurance']!.text = _details.healthInsurance.toCustomString();
    _controllers['parentHealthInsurance']!.text = _details.parentHealthInsurance.toCustomString();
    _controllers['pensionInsurance']!.text = _details.pensionInsurance.toCustomString();
    _controllers['socialSecurity']!.text = _details.socialSecurity.toCustomString();
    _controllers['pvd']!.text = _details.pvd.toCustomString();
    _controllers['rmf']!.text = _details.rmf.toCustomString();
    _controllers['ssf']!.text = _details.ssf.toCustomString();
    _controllers['gorSov']!.text = _details.gorSov.toCustomString();
    _controllers['thaiESG']!.text = _details.thaiESG.toCustomString();
  }

  double _parseController(TextEditingController controller) {
    return double.tryParse(controller.text.replaceAll(',', '')) ?? 0.0;
  }
  
  void _updateDetailsFromControllers() {
    setState(() {
      _details = GuaranteeDetails(
        lifeInsurance: _parseController(_controllers['lifeInsurance']!),
        healthInsurance: _parseController(_controllers['healthInsurance']!),
        parentHealthInsurance: _parseController(_controllers['parentHealthInsurance']!),
        pensionInsurance: _parseController(_controllers['pensionInsurance']!),
        socialSecurity: _parseController(_controllers['socialSecurity']!),
        pvd: _parseController(_controllers['pvd']!),
        rmf: _parseController(_controllers['rmf']!),
        ssf: _parseController(_controllers['ssf']!),
        gorSov: _parseController(_controllers['gorSov']!),
        thaiESG: _parseController(_controllers['thaiESG']!),
        // The totalDeduction getter in the model will calculate the final value
      );
    });
  }

  void _onSaveAndExit() async {
    _updateDetailsFromControllers();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('guarantee_lifeInsurance', _controllers['lifeInsurance']!.text);
    await prefs.setString('guarantee_healthInsurance', _controllers['healthInsurance']!.text);
    await prefs.setString('guarantee_parentHealthInsurance', _controllers['parentHealthInsurance']!.text);
    await prefs.setString('guarantee_pensionInsurance', _controllers['pensionInsurance']!.text);
    await prefs.setString('guarantee_socialSecurity', _controllers['socialSecurity']!.text);
    await prefs.setString('guarantee_pvd', _controllers['pvd']!.text);
    await prefs.setString('guarantee_rmf', _controllers['rmf']!.text);
    await prefs.setString('guarantee_ssf', _controllers['ssf']!.text);
    await prefs.setString('guarantee_gorSov', _controllers['gorSov']!.text);
    await prefs.setString('guarantee_thaiESG', _controllers['thaiESG']!.text);

    if (mounted) {
      Navigator.of(context).pop(_details);
    }
  }

  String _formatCurrency(double amount) {
    return NumberFormat("#,##0.00").format(amount);
  }

  @override
  void dispose() {
    // Dispose all controllers
    _controllers.forEach((key, controller) {
      controller.dispose();
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final appBarHeight = screenHeight * 0.1;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(appBarHeight),
        child: AppBar(
          backgroundColor: const Color(0xFF356859),
          elevation: 0,
          automaticallyImplyLeading: false,
          title: Row(
            children: [
              const Icon(Icons.savings, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Savings, Insurance, and Investments',
                  style: GoogleFonts.sarabun(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      "Insurance",
                      style: GoogleFonts.sarabun(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildInsuranceItem(
                      index: 0,
                      label: "Life Insurance Premium\n(Max deduction 100,000 THB)",
                      controller: _controllers['lifeInsurance']!,
                      condition: "Coverage period at least 10 years",
                    ),
                    _buildInsuranceItem(
                      index: 1,
                      label: "Personal Health Insurance Premium\n(Max deduction 25,000 THB)",
                      controller: _controllers['healthInsurance']!,
                      condition: "Combined with life insurance, must not exceed 100,000 THB",
                    ),
                    _buildInsuranceItem(
                      index: 2,
                      label: "Parent Health Insurance Premium\n(Max deduction 15,000 THB)",
                      controller: _controllers['parentHealthInsurance']!,
                      condition: "Parents' income not exceeding 30,000 THB/year",
                    ),
                    _buildInsuranceItem(
                      index: 3,
                      label: "Pension Life Insurance Premium\n(Max deduction 200,000 THB)",
                      controller: _controllers['pensionInsurance']!,
                      condition: "Not exceeding 15% of income, and combined with other pension funds, must not exceed 500,000 THB",
                    ),
                    _buildInsuranceItem(
                      index: 4,
                      label: "Social Security Premium\n(Max deduction 9,000 THB)",
                      controller: _controllers['socialSecurity']!,
                      condition: "As actually paid",
                    ),
                    const SizedBox(height: 30),
                    Text(
                      "Savings and Investments",
                      style: GoogleFonts.sarabun(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildInsuranceItem(
                      index: 5,
                      label: "Provident Fund (PVD) / GPF",
                      controller: _controllers['pvd']!,
                      condition: "Not exceeding 15% of salary, and up to 500,000 THB",
                    ),
                    _buildInsuranceItem(
                      index: 6,
                      label: "Retirement Mutual Fund (RMF)",
                      controller: _controllers['rmf']!,
                      condition: "Not exceeding 30% of income, and up to 500,000 THB",
                    ),
                    _buildInsuranceItem(
                      index: 7,
                      label: "Super Savings Fund (SSF)",
                      controller: _controllers['ssf']!,
                      condition: "Not exceeding 30% of income, and up to 200,000 THB",
                    ),
                    _buildInsuranceItem(
                      index: 8,
                      label: "National Savings Fund (NSF)",
                      controller: _controllers['gorSov']!,
                      condition: "Up to 30,000 THB/year",
                    ),
                     _buildInsuranceItem(
                      index: 9,
                      label: "Thai ESG Fund",
                      controller: _controllers['thaiESG']!,
                      condition: "Not exceeding 30% of income, and up to 100,000 THB",
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
          Container(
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
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Deduction:',
                      style: GoogleFonts.sarabun(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${NumberFormat("#,##0").format(_details.totalDeduction)} THB',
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
                      onPressed: () {
                        Navigator.pop(context);
                      },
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
                      onPressed: _onSaveAndExit,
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
        ],
      ),
    );
  }

  Widget _buildInsuranceItem({
    required int index,
    required String label,
    required TextEditingController controller,
    required String condition,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(color: Colors.grey),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            ),
            IconButton(
              icon: Icon(_isExpanded[index] ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down),
              onPressed: () => setState(() => _isExpanded[index] = !_isExpanded[index]),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text("Enter Amount:", style: GoogleFonts.sarabun(fontSize: 14)),
            const SizedBox(width: 8),
            SizedBox(
              width: 150,
              height: 44,
              child: TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.right,
                style: const TextStyle(color: Colors.black87, fontSize: 16),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey.shade200,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade500)),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.blue.shade600, width: 2)),
                  suffixText: ' THB',
                  suffixStyle: GoogleFonts.sarabun(fontSize: 14)
                ),
                onChanged: (_) => _updateDetailsFromControllers(),
              ),
            ),
          ],
        ),
        if (_isExpanded[index])
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text("Condition: $condition", style: GoogleFonts.sarabun(color: Colors.red[700], fontSize: 14)),
          ),
        const SizedBox(height: 14),
      ],
    );
  }
}

extension on double {
  String toCustomString() => this > 0 ? toInt().toString() : '';
}
