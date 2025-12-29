import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

// --- Data Model for Stimulus ---
class StimulusDetails {
  final double easyEReceipt;
  final double homeInterest;
  final double newHomeConstruction;
  final double floodHomeRepair;
  final double floodCarRepair;

  StimulusDetails({
    this.easyEReceipt = 0.0,
    this.homeInterest = 0.0,
    this.newHomeConstruction = 0.0,
    this.floodHomeRepair = 0.0,
    this.floodCarRepair = 0.0,
  });

  // Calculate total deductible amount based on tax rules
  double get totalDeduction {
    final easyEReceiptDeductible = easyEReceipt.clamp(0.0, 50000.0);
    final homeInterestDeductible = homeInterest.clamp(0.0, 100000.0);
    final newHomeConstructionDeductible = newHomeConstruction.clamp(0.0, 100000.0);
    final floodHomeRepairDeductible = floodHomeRepair.clamp(0.0, 100000.0);
    final floodCarRepairDeductible = floodCarRepair.clamp(0.0, 30000.0);
    
    return easyEReceiptDeductible + homeInterestDeductible + 
           newHomeConstructionDeductible + floodHomeRepairDeductible + 
           floodCarRepairDeductible;
  }
}


class StimulusPage extends StatefulWidget {
  final double incomeAfterExpenses;
  final StimulusDetails? initialDetails;

  const StimulusPage({
    super.key,
    required this.incomeAfterExpenses,
    this.initialDetails,
  });

  @override
  State<StimulusPage> createState() => _StimulusPageState();
}

class _StimulusPageState extends State<StimulusPage> {
  late StimulusDetails _details;
  late TextEditingController _easyEReceiptController;
  late TextEditingController _homeInterestController;
  final Map<String, TextEditingController> _controllers = {
    'easyEReceipt': TextEditingController(),
    'homeInterest': TextEditingController(),
    'newHomeConstruction': TextEditingController(),
    'floodHomeRepair': TextEditingController(),
    'floodCarRepair': TextEditingController(),
  };

  @override
  void initState() {
    super.initState();
    _details = widget.initialDetails ?? StimulusDetails();
    _loadAndInitializeData(); // Load data when page opens
  }

  Future<void> _loadAndInitializeData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _controllers['easyEReceipt']!.text = prefs.getString('stimulus_easyEReceipt') ?? '';
      _controllers['homeInterest']!.text = prefs.getString('stimulus_homeInterest') ?? '';
      _controllers['newHomeConstruction']!.text = prefs.getString('stimulus_newHomeConstruction') ?? '';
      _controllers['floodHomeRepair']!.text = prefs.getString('stimulus_floodHomeRepair') ?? '';
      _controllers['floodCarRepair']!.text = prefs.getString('stimulus_floodCarRepair') ?? '';
      _updateDetailsFromControllers(); // Calculate total on load
    });
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('stimulus_easyEReceipt', _controllers['easyEReceipt']!.text);
    await prefs.setString('stimulus_homeInterest', _controllers['homeInterest']!.text);
    await prefs.setString('stimulus_newHomeConstruction', _controllers['newHomeConstruction']!.text);
    await prefs.setString('stimulus_floodHomeRepair', _controllers['floodHomeRepair']!.text);
    await prefs.setString('stimulus_floodCarRepair', _controllers['floodCarRepair']!.text);
  }

  void _updateDetailsFromControllers() {
    setState(() {
      _details = StimulusDetails(
        easyEReceipt: _parseController(_controllers['easyEReceipt']!),
        homeInterest: _parseController(_controllers['homeInterest']!),
        newHomeConstruction: _parseController(_controllers['newHomeConstruction']!),
        floodHomeRepair: _parseController(_controllers['floodHomeRepair']!),
        floodCarRepair: _parseController(_controllers['floodCarRepair']!),
      );
    });
  }

  double _parseController(TextEditingController controller) {
    return double.tryParse(controller.text.replaceAll(',', '')) ?? 0.0;
  }

  String _formatCurrency(double value) {
    return NumberFormat.currency(locale: 'th_TH', symbol: '฿').format(value);
  }
  
  void _onSaveAndExit() async {
    await _saveData();
    // Re-create details from controllers one last time to ensure it's up to date
    final details = StimulusDetails(
      easyEReceipt: _parseController(_controllers['easyEReceipt']!),
      homeInterest: _parseController(_controllers['homeInterest']!),
      newHomeConstruction: _parseController(_controllers['newHomeConstruction']!),
      floodHomeRepair: _parseController(_controllers['floodHomeRepair']!),
      floodCarRepair: _parseController(_controllers['floodCarRepair']!),
    );
    if (mounted) {
       ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('บันทึกข้อมูลเรียบร้อยแล้ว', style: GoogleFonts.sarabun()), backgroundColor: Colors.green),
      );
      Navigator.of(context).pop(details);
    }
  }

  @override
  void dispose() {
    _controllers.forEach((_, controller) => controller.dispose());
    super.dispose();
  }

  Widget _buildDeductionItem({
    required String title,
    required String subtitle,
    required String maxDeduction,
    required TextEditingController controller,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.sarabun(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF356859))),
          const SizedBox(height: 4),
          Text(subtitle, style: GoogleFonts.sarabun(fontSize: 14, color: Colors.grey.shade700)),
          const SizedBox(height: 12),
          Text('Maximum Deductible: $maxDeduction', style: GoogleFonts.sarabun(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 12),
          TextFormField(
            controller: controller,
            decoration: InputDecoration(
              labelText: 'Actual Amount Paid',
              fillColor: Colors.grey[100],
              filled: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
              suffixText: 'THB',
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _updateDetailsFromControllers(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final appBarHeight = screenHeight * 0.1;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(appBarHeight),
        child: AppBar(
          backgroundColor: const Color(0xFF356859),
          elevation: 0,
          automaticallyImplyLeading: false,
          title: Row(
            children: [
              const Icon(Icons.account_balance, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Text(
                'Economic Stimulus Projects',
                style: GoogleFonts.sarabun(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
              child: Column(
                  children: [
                  _buildDeductionItem(
                    title: 'Easy e-Receipt Project',
                    subtitle: 'Spending between Jan 1 – Feb 15, 2024 with electronic tax invoice',
                    maxDeduction: '50,000 THB',
                    controller: _controllers['easyEReceipt']!,
                  ),
                  const Divider(),
                  _buildDeductionItem(
                    title: 'Home Loan Interest',
                    subtitle: 'As actually paid',
                    maxDeduction: '100,000 THB',
                    controller: _controllers['homeInterest']!,
                  ),
                  const Divider(),
                  _buildDeductionItem(
                    title: 'Flood Home Repair',
                    subtitle: 'Paid during 2023',
                    maxDeduction: '100,000 THB',
                    controller: _controllers['floodHomeRepair']!,
                  ),
                  const Divider(),
                  _buildDeductionItem(
                    title: 'Flood Car Repair',
                    subtitle: 'Paid during 2023',
                    maxDeduction: '30,000 THB',
                    controller: _controllers['floodCarRepair']!,
                  ),
                  const SizedBox(height: 20),
                ],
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
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Deductible:',
                      style: GoogleFonts.sarabun(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${NumberFormat("#,##0.00").format(_details.totalDeduction)} THB',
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
}
