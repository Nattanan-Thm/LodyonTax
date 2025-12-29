// select_income_type_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'employee_tax_page.dart';
import 'freelancer_tax_page.dart';
import 'package:http/http.dart' as http; // เพิ่ม import สำหรับ http
import 'dart:convert'; // สำหรับ json

class SelectIncomeTypePage extends StatelessWidget {
  final Color primaryColor = const Color(0xFF356859); // deep green
  final Color backgroundColor = const Color(0xFFFFFFFF); // white
  final Color textColor = const Color(0xFF222222); // dark gray
  // แก้ไขประเภทของ callback ให้รับค่า double
  final ValueChanged<double>? onStartDeduction;

  const SelectIncomeTypePage({Key? key, this.onStartDeduction})
    : super(key: key);

  // เพิ่มฟังก์ชันสำหรับส่งประเภทรายได้ไป backend
  Future<void> _sendIncomeTypeToBackend(String type) async {
    // ตัวอย่าง URL backend (เปลี่ยนตามจริง)
    const String url = 'https://your-backend-url.com/api/income-type';
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'type': type}),
      );
      // สามารถเช็ค response.statusCode ได้ถ้าต้องการ
    } catch (e) {
      // handle error เช่น print(e)
    }
  }

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        toolbarHeight: screenHeight * 0.1,
        backgroundColor: primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'Select Income Type',
          style: GoogleFonts.sarabun(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 8),
                Text(
                  'Please select your income type',
                  style: GoogleFonts.sarabun(fontSize: 26, fontWeight: FontWeight.bold, color: textColor),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'So we can calculate your tax accurately',
                  style: GoogleFonts.sarabun(fontSize: 16, color: textColor.withOpacity(0.7)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                _incomeCard(
                  context: context,
                  icon: Icons.badge,
                  label: 'Employee',
                  description: 'Income from salary, wages, and other earnings',
                  onTap: () async {
                    await _sendIncomeTypeToBackend('type1');
                    final result = await Navigator.push<double>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const EmployeeIncomePage(),
                      ),
                    );
                    if (onStartDeduction != null) {
                      onStartDeduction!(result ?? 0.0);
                    }
                  },
                ),
                const SizedBox(height: 32),
                _incomeCard(
                  context: context,
                  icon: Icons.apartment,
                  label: 'Freelancer / Self-employed',
                  description: 'Income from general contracting, own business, etc.',
                  onTap: () async {
                    await _sendIncomeTypeToBackend('type2');
                    final result = await Navigator.push<double>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const FreelancerTaxPage(),
                      ),
                    );
                    if (onStartDeduction != null) {
                      onStartDeduction!(result ?? 0.0);
                    }
                  },
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _incomeCard({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String description,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      margin: const EdgeInsets.symmetric(horizontal: 0),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 60, color: primaryColor),
          const SizedBox(height: 18),
          Text(
            label,
            style: GoogleFonts.sarabun(fontSize: 22, fontWeight: FontWeight.bold, color: textColor),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: GoogleFonts.sarabun(fontSize: 15, color: textColor.withOpacity(0.7)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 100,
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
                elevation: 0,
              ),
              child: Text(
                'Select',
                style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
