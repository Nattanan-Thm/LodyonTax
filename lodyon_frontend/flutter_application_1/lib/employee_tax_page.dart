import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // สำหรับใช้ Google Fonts
import 'package:intl/intl.dart'; // สำหรับ NumberFormat
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http; // เพิ่ม
import 'dart:convert'; // เพิ่ม
import 'tax_data_manager.dart';
// import 'calculate_employ.dart'; // ไม่จำเป็นต้อง import DeductionPage โดยตรงอีกต่อไปถ้าจะไปผ่าน MainNavigation
import 'main.dart'; // *** เพิ่มการ import main.dart เพื่อเข้าถึง MainNavigation ***
import 'select_income_type_page.dart';

class EmployeeIncomePage extends StatefulWidget {
  const EmployeeIncomePage({Key? key}) : super(key: key);

  @override
  State<EmployeeIncomePage> createState() => _EmployeeIncomePageState();
}

class _EmployeeIncomePageState extends State<EmployeeIncomePage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController salaryController = TextEditingController();
  final TextEditingController bonusController = TextEditingController();
  final TextEditingController commissionController = TextEditingController();
  final TextEditingController otController = TextEditingController();
  final TextEditingController otherIncomeController = TextEditingController();

  double totalGrossIncome = 0; // เงินได้พึงประเมินรวมก่อนหักค่าใช้จ่าย
  double standardDeduction = 0; // ค่าใช้จ่ายแบบเหมา
  double incomeAfterStandardDeduction =
      0; // เงินได้หลังหักค่าใช้จ่าย (จะถูกส่งไป DeductionPage)

  @override
  void initState() {
    super.initState();
    // เพิ่ม Listener เพื่อคำนวณใหม่ทุกครั้งที่มีการเปลี่ยนแปลงค่าในช่องกรอก
    salaryController.addListener(_calculateIncome);
    bonusController.addListener(_calculateIncome);
    commissionController.addListener(_calculateIncome);
    otController.addListener(_calculateIncome);
    otherIncomeController.addListener(_calculateIncome);
  }

  void _calculateIncome() {
    // ต้องทำความสะอาดค่าที่กรอกก่อนแปลงเป็น double (เผื่อมีเครื่องหมายจุลภาค)
    double salary =
        double.tryParse(salaryController.text.replaceAll(',', '')) ?? 0.0;
    double bonus =
        double.tryParse(bonusController.text.replaceAll(',', '')) ?? 0.0;
    double commission =
        double.tryParse(commissionController.text.replaceAll(',', '')) ?? 0.0;
    double ot = double.tryParse(otController.text.replaceAll(',', '')) ?? 0.0;
    double otherIncome =
        double.tryParse(otherIncomeController.text.replaceAll(',', '')) ?? 0.0;

    setState(() {
      totalGrossIncome = salary + bonus + commission + ot + otherIncome;

      // ค่าใช้จ่ายแบบเหมาสำหรับเงินได้ 40(1) คือ 50% แต่ไม่เกิน 100,000 บาท
      double calculatedDeduction = totalGrossIncome * 0.50;
      standardDeduction = calculatedDeduction.clamp(0, 100000.0);

      incomeAfterStandardDeduction = (totalGrossIncome - standardDeduction)
          .clamp(0, double.infinity);
    });
  }

  Future<void> _clearDeductionData() async {
    final prefs = await SharedPreferences.getInstance();
    // A list of all keys related to deductions to be cleared.
    final keysToClear = [
      // Donation
      'donation_general', 'donation_edonation', 'donation_political',
      'donation_general_checked',
      'donation_edonation_checked',
      'donation_political_checked',
      // Stimulus
      'stimulus_easyEReceipt', 'stimulus_homeInterest',
      // Guarantee
      'guarantee_lifeInsurance',
      'guarantee_healthInsurance',
      'guarantee_parentHealthInsurance',
      'guarantee_pensionInsurance', 'guarantee_socialSecurity', 'guarantee_pvd',
      'guarantee_rmf', 'guarantee_ssf', 'guarantee_gorSov', 'guarantee_thaiESG',
      // Personal Family (excluding marital status etc. which are profile data)
      'personal_family_spouse',
      'personal_family_child',
      'personal_family_parent',
      'personal_family_self', // This might be one to reconsider if it's set elsewhere
      // Also clear the final calculated tax from the previous run
      'taxPayable',
    ];

    for (String key in keysToClear) {
      if (await prefs.containsKey(key)) {
        await prefs.remove(key);
      }
    }
  }

  // Function to format currency
  String _formatCurrency(double amount) {
    return NumberFormat("#,##0.00").format(amount);
  }

  @override
  void dispose() {
    salaryController.dispose();
    bonusController.dispose();
    commissionController.dispose();
    otController.dispose();
    otherIncomeController.dispose();
    super.dispose();
  }

  Widget _buildInputField(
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
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        keyboardType: TextInputType.number,
        validator: (value) {
          if (requiredField && (value == null || value.isEmpty)) {
            return 'กรุณากรอกข้อมูลช่องนี้';
          }
          // ตรวจสอบตัวเลขโดยไม่สนใจจุลภาค
          if (value != null &&
              value.isNotEmpty &&
              double.tryParse(value.replaceAll(',', '')) == null) {
            return 'กรุณากรอกตัวเลขเท่านั้น';
          }
          return null;
        },
        onChanged: (value) {
          // ไม่ต้องเรียก _calculateIncome() ตรงนี้เพราะมี Listener แล้ว
          // แต่ถ้าต้องการให้มัน re-render เร็วขึ้น อาจจะเรียก setState() ว่างๆ
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final blueHeight = screenHeight * 0.15;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(blueHeight),
        child: Container(
          color: const Color(0xFF356859), // deep green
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
                    MaterialPageRoute(
                      builder: (context) => const SelectIncomeTypePage(),
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
                  Text(
                    'Employee Income',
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
        children: [
          Expanded(
            child: Container(
              color: const Color(0xFFF4F6F8),
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                        Text(
                          'Enter assessable income received from employment',
                          style: GoogleFonts.sarabun(
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                        ),
                    const SizedBox(height: 16),

                    // ไม่มีช่องเลือกวันที่
                    _buildInputField(
                          'Base Salary',
                      salaryController,
                      requiredField: true,
                    ),
                        _buildInputField('Annual Bonus', bonusController),
                        _buildInputField('Commission', commissionController),
                        _buildInputField('Overtime (OT)', otController),
                    _buildInputField(
                          'Other Income (e.g. travel allowance, meeting allowance, training income)',
                      otherIncomeController,
                    ),

                    const SizedBox(height: 24),
                    const Divider(thickness: 1, height: 1),
                    const SizedBox(height: 16),
                        _buildSummaryRow('Total Assessable Income', totalGrossIncome),
                    const SizedBox(height: 8),
                        _buildSummaryRow(
                          'Standard Deduction\n(50% up to 100,000)',
                      standardDeduction,
                    ),
                    const SizedBox(height: 8),
                    const Divider(thickness: 1, height: 1),
                    const SizedBox(height: 8),
                        _buildSummaryRow(
                          'Net Income After Deduction',
                      incomeAfterStandardDeduction,
                      isHighlighted: true,
                    ),
                    const SizedBox(height: 32),
                    Center(
                      child: ElevatedButton(
                        onPressed: () async {
                          if (_formKey.currentState!.validate()) {
                            await _clearDeductionData();

                            double salary =
                                double.tryParse(
                                  salaryController.text.replaceAll(',', ''),
                                ) ??
                                0.0;
                            double bonus =
                                double.tryParse(
                                  bonusController.text.replaceAll(',', ''),
                                ) ??
                                0.0;
                            double commission =
                                double.tryParse(
                                  commissionController.text.replaceAll(',', ''),
                                ) ??
                                0.0;
                            double ot =
                                double.tryParse(
                                  otController.text.replaceAll(',', ''),
                                ) ??
                                0.0;
                            double otherIncome =
                                double.tryParse(
                                  otherIncomeController.text.replaceAll(
                                    ',',
                                    '',
                                  ),
                                ) ??
                                0.0;
                            double otherIncomeSum =
                                bonus + commission + ot + otherIncome;

                            // ดึง user_id จาก API /me
                            int userId = 0;
                            try {
                              final prefs =
                                  await SharedPreferences.getInstance();
                              String? token =
                                  prefs.getString('token') ??
                                  prefs.getString('access_token') ??
                                  prefs.getString('jwt');
                              if (token != null && token.isNotEmpty) {
                                final meRes = await http.get(
                                  Uri.parse('http://localhost:8000/me'),
                                  headers: {'Authorization': 'Bearer $token'},
                                );
                                if (meRes.statusCode == 200) {
                                  final meData = jsonDecode(meRes.body);
                                  userId = meData['id'] ?? 0;
                                }
                              }
                            } catch (_) {}

                            // ใช้วันที่วันนี้
                            final now = DateTime.now();
                            final receivedDate =
                                "${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
                            final month = now.month;
                            final year = now.year;

                            // เตรียม token
                            final prefs = await SharedPreferences.getInstance();
                            String? token =
                                prefs.getString('token') ??
                                prefs.getString('access_token') ??
                                prefs.getString('jwt');

                            // POST ไป backend (ไม่ต้องส่ง user_id)
                            try {
                              final uri = Uri.parse(
                                'http://localhost:8000/incomes/',
                              );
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
                              if (res.statusCode != 200 &&
                                  res.statusCode != 201) {
                                throw Exception(
                                  'ไม่สามารถบันทึกข้อมูลรายได้ได้',
                                );
                              }
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'เกิดข้อผิดพลาดในการบันทึกข้อมูล: $e',
                                  ),
                                ),
                              );
                              return;
                            }

                            // Save the new income figures to SharedPreferences
                            await prefs.setDouble(
                              'grossIncome',
                              totalGrossIncome,
                            );
                            await prefs.setDouble(
                              'netIncomeAfterStandardDeduction',
                              incomeAfterStandardDeduction,
                            );

                            Provider.of<TaxDataManager>(
                              context,
                              listen: false,
                            ).loadData();

                            Navigator.of(
                              context,
                              rootNavigator: true,
                            ).pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder:
                                    (context) => MainNavigation(
                                      initialIndex: 0,
                                      incomeFromPreviousPage:
                                          incomeAfterStandardDeduction,
                                    ),
                              ),
                              (Route<dynamic> route) => false,
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(
                            0xFF356859,
                          ), // deep green
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 15,
                          ),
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
                        const Text(
                          'Note: Assessable income under Section 40(1), such as salary and wages, can be deducted at a flat rate of 50% but not exceeding 100,000 Baht.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    double value, {
    bool isHighlighted = false,
  }) {
    final valueStyle = GoogleFonts.sarabun(
      fontSize: isHighlighted ? 20 : 18,
      fontWeight: FontWeight.bold,
      color: isHighlighted ? const Color(0xFF356859) : Colors.black87,
    );
    final labelStyle = GoogleFonts.sarabun(fontSize: 16, color: Colors.black54);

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
