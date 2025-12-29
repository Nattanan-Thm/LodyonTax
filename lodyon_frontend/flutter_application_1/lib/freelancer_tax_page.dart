// freelancer_tax_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'main.dart'; // ยังคงต้อง import MainNavigation เพื่อให้สามารถ push ไปได้
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'deduction_page.dart'; // เพิ่ม import
import 'select_income_type_page.dart'; // Import the selection page
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'tax_data_manager.dart';

class FreelancerTaxPage extends StatefulWidget {
  const FreelancerTaxPage({Key? key}) : super(key: key);

  @override
  State<FreelancerTaxPage> createState() => _FreelancerTaxPageState();
}

class _FreelancerTaxPageState extends State<FreelancerTaxPage> {
  final _formKey = GlobalKey<FormState>();

  // แยก Controller ตามประเภทการหักค่าใช้จ่าย
  final TextEditingController _incomeType3Controller = TextEditingController(); // 40(3) หักเหมา 50% cap 100k
  final TextEditingController _incomeType7Controller = TextEditingController(); // 40(7) หักเหมา 60%
  final TextEditingController _incomeType8Controller = TextEditingController(); // 40(8) หักเหมา 60%

  double _totalGrossIncome = 0;
  double _totalDeductibleExpenses = 0;
  double _incomeAfterExpenses = 0;

  @override
  void initState() {
    super.initState();
    // เพิ่ม Listeners ให้กับทุก Controller
    _incomeType3Controller.addListener(_calculateAll);
    _incomeType7Controller.addListener(_calculateAll);
    _incomeType8Controller.addListener(_calculateAll);
  }

  void _calculateAll() {
    final income3 = double.tryParse(_incomeType3Controller.text.replaceAll(',', '')) ?? 0.0;
    final income7 = double.tryParse(_incomeType7Controller.text.replaceAll(',', '')) ?? 0.0;
    final income8 = double.tryParse(_incomeType8Controller.text.replaceAll(',', '')) ?? 0.0;

    // คำนวณค่าใช้จ่ายสำหรับแต่ละประเภท
    // 40(3) หักเหมา 50% ไม่เกิน 100,000
    final expense3 = (income3 * 0.5).clamp(0.0, 100000.0);
    // 40(7) หักเหมา 60%
    final expense7 = income7 * 0.6;
    // 40(8) หักเหมา 60%
    final expense8 = income8 * 0.6;

    setState(() {
      _totalGrossIncome = income3 + income7 + income8;
      _totalDeductibleExpenses = expense3 + expense7 + expense8;
      _incomeAfterExpenses = _totalGrossIncome - _totalDeductibleExpenses;
    });
  }

  Future<void> _clearDeductionData() async {
    final prefs = await SharedPreferences.getInstance();
    // A list of all keys related to deductions to be cleared.
    final keysToClear = [
      // Donation
      'donation_general', 'donation_edonation', 'donation_political',
      'donation_general_checked', 'donation_edonation_checked', 'donation_political_checked',
      // Stimulus
      'stimulus_easyEReceipt', 'stimulus_homeInterest',
      // Guarantee
      'guarantee_lifeInsurance', 'guarantee_healthInsurance', 'guarantee_parentHealthInsurance',
      'guarantee_pensionInsurance', 'guarantee_socialSecurity', 'guarantee_pvd',
      'guarantee_rmf', 'guarantee_ssf', 'guarantee_gorSov', 'guarantee_thaiESG',
      // Personal Family (excluding marital status etc. which are profile data)
      'personal_family_spouse', 'personal_family_child', 'personal_family_parent',
      'personal_family_self',
      // Also clear the final calculated tax from the previous run
      'taxPayable'
    ];

    for (String key in keysToClear) {
      if (await prefs.containsKey(key)) {
        await prefs.remove(key);
      }
    }
  }

  double get incomeAfterExpenses => _incomeAfterExpenses;

  String _formatCurrency(double amount) {
    return NumberFormat("#,##0.00").format(amount);
  }

  @override
  void dispose() {
    _incomeType3Controller.dispose();
    _incomeType7Controller.dispose();
    _incomeType8Controller.dispose();
    super.dispose();
  }

  Widget buildInputField(
    String label,
    TextEditingController controller, {
    bool requiredField = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.sarabun(color: Colors.grey[600]),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF356859), width: 2.0),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        keyboardType: TextInputType.number,
        validator: (value) {
          // Allow empty value for non-required fields
          if (value != null && value.isNotEmpty && double.tryParse(value.replaceAll(',', '')) == null) {
            return 'กรุณากรอกตัวเลขเท่านั้น';
          }
          return null;
        },
        onChanged: (value) {
          _calculateAll();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = GoogleFonts.sarabun(fontSize: 16);
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(screenHeight * 0.15),
        child: Container(
          color: const Color(0xFF356859),
          alignment: Alignment.bottomLeft,
          padding: const EdgeInsets.only(left: 10, bottom: 16),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios,
                  color: Colors.white,
                  size: 22,
                ),
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (context) => const SelectIncomeTypePage()),
                  );
                },
              ),
              const SizedBox(width: 8),
              Text(
                'Freelance Income',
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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(24),
              color: const Color(0xFFF4F6F8),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    Text(
                      'Enter assessable income by category for standard expense deduction',
                      style: GoogleFonts.sarabun(fontSize: 16, color: Colors.black87),
                    ),
                    const SizedBox(height: 20),
                    buildInputField(
                      'Income 40(3) - Royalties, Goodwill',
                      _incomeType3Controller,
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Text(
                        '(Deduct 50% up to 100,000 THB)',
                        style: GoogleFonts.sarabun(fontSize: 13, color: Colors.grey[600]),
                      ),
                    ),
                    const SizedBox(height: 12),
                    buildInputField(
                      'Income 40(7) - Contract Work (self-invested)',
                      _incomeType7Controller,
                    ),
                     const SizedBox(height: 4),
                     Padding(
                       padding: const EdgeInsets.only(left: 8.0),
                       child: Text(
                        '(Deduct 60%)',
                        style: GoogleFonts.sarabun(fontSize: 13, color: Colors.grey[600]),
                                     ),
                     ),
                    const SizedBox(height: 12),
                     buildInputField(
                      'Income 40(8) - Business, Commerce, Transport',
                      _incomeType8Controller,
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Text(
                        '(Deduct 60%)',
                        style: GoogleFonts.sarabun(fontSize: 13, color: Colors.grey[600]),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Divider(thickness: 1, height: 1),
                    const SizedBox(height: 16),
                    _buildSummaryRow(
                      'Total Assessable Income',
                      _totalGrossIncome,
                    ),
                    const SizedBox(height: 8),
                    _buildSummaryRow(
                      'Total Deductible Expenses\n(40(3): 50% up to 100,000, 40(7)(8): 60%)',
                      _totalDeductibleExpenses,
                    ),
                    const SizedBox(height: 8),
                    const Divider(thickness: 1, height: 1),
                    const SizedBox(height: 8),
                    _buildSummaryRow(
                      'Income After Expenses',
                      incomeAfterExpenses,
                      isHighlighted: true,
                    ),
                    const SizedBox(height: 32),

                    Center(
                      child: ElevatedButton(
                        onPressed: () async {
                          // Validate all fields before proceeding
                           if (_formKey.currentState!.validate()) {
                            // Start by clearing all previous deduction and tax data
                            await _clearDeductionData();

                            // เตรียมข้อมูลรายได้
                            double salary = double.tryParse(_incomeType3Controller.text.replaceAll(',', '')) ?? 0.0;
                            double bonus = double.tryParse(_incomeType7Controller.text.replaceAll(',', '')) ?? 0.0;
                            double commission = double.tryParse(_incomeType8Controller.text.replaceAll(',', '')) ?? 0.0;
                            double otherIncomeSum = bonus + commission;

                            // ใช้วันที่วันนี้
                            final now = DateTime.now();
                            final receivedDate = "${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}",
                                  month = now.month,
                                  year = now.year;

                            // เตรียม token
                            final prefs = await SharedPreferences.getInstance();
                            String? token = prefs.getString('token') ?? prefs.getString('access_token') ?? prefs.getString('jwt');

                            // POST ไป backend (ไม่ต้องส่ง user_id)
                            try {
                              final uri = Uri.parse('http://localhost:8000/incomes/');
                              final data = {
                                "salary": salary,
                                "otherIncome": otherIncomeSum,
                                "receivedDate": receivedDate,
                                "month": month,
                                "year": year,
                              };
                              // ignore: avoid_print
                              print('ส่งข้อมูลไป backend: $data');
                              final res = await http.post(
                                uri,
                                headers: {
                                  'Content-Type': 'application/json',
                                  if (token != null && token.isNotEmpty)
                                    'Authorization': 'Bearer $token',
                                },
                                body: jsonEncode(data),
                              );
                              if (res.statusCode != 200 && res.statusCode != 201) {
                                throw Exception('ไม่สามารถบันทึกข้อมูลรายได้ได้');
                              }
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('เกิดข้อผิดพลาดในการบันทึกข้อมูล: $e'),
                                ),
                              );
                              return;
                            }

                            // Save the new annual income and clear old tax payable value
                            await prefs.setDouble('grossIncome', _totalGrossIncome);
                            await prefs.setDouble('netIncomeAfterStandardDeduction', incomeAfterExpenses);
                            
                            // Manually trigger the update notifier so HomePage refreshes
                            Provider.of<TaxDataManager>(context, listen: false)
                                .loadData();

                            Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder: (context) => MainNavigation(
                                  initialIndex: 0, // ไปที่หน้าแรก (Deduction)
                                  incomeFromPreviousPage: incomeAfterExpenses,
                                ),
                              ),
                              (Route<dynamic> route) => false,
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF356859),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 40, vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 3,
                        ),
                        child: const Text(
                          'Continue',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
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
