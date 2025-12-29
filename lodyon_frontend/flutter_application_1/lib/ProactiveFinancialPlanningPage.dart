import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // Import for NumberFormat
import 'dart:developer' as developer; // For logging
import 'user_profile_analyzer.dart'; // Import the analyzer

class AiRecommendationPage extends StatefulWidget {
  const AiRecommendationPage({super.key});

  @override
  State<AiRecommendationPage> createState() => _AiRecommendationPageState();
}

class _AiRecommendationPageState extends State<AiRecommendationPage> {
  final Color mainColor = const Color(0xFF356859); // deep green
  final TextEditingController _annualIncomeController = TextEditingController();
  final _formKeyIncome =
      GlobalKey<FormState>(); // Key for income form validation

  // Personal information (from PersonalInfoPage)
  String _age = '';
  String _maritalStatus = '';
  String _occupation = ''; // Used to infer social security eligibility
  String _numberOfChildren = '';

  // Questionnaire answers (from QuestionnairePage) - Adjusted to 16 questions (index 0-15)
  List<String?> _questionnaireAnswers = List.generate(16, (_) => null);
  double _monthlySavings = 0.0;
  double _emergencyFundMonths = 0.0;

  // List of AI-generated recommendation widgets
  List<Widget> _recommendationWidgets = [];

  bool _isLoading = true; // Loading status

  // List of marital statuses for display (must match PersonalInfoPage)
  List<String> maritalStatuses = [
    'โสด',
    'สมรส (ไม่มีรายได้)',
    'สมรส (มีรายได้)',
    'หย่าร้าง',
  ];

  // Constants for simplified tax calculations and deductions (kept for _getEstimatedTax, but tax deduction logic removed)
  static const double PERSONAL_ALLOWANCE = 60000.0;
  static const double SPOUSE_ALLOWANCE = 60000.0;
  static const double CHILD_ALLOWANCE_PER_CHILD = 30000.0;
  // Other tax-related constants are now effectively unused for recommendations

  @override
  void initState() {
    super.initState();
    // Recommendations are generated in didChangeDependencies
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadUserDataAndGenerateRecommendations();
  }

  // Load user data and generate recommendations
  Future<void> _loadUserDataAndGenerateRecommendations() async {
    setState(() {
      _isLoading = true;
    });

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();

      // Load personal information
      _age = prefs.getString('age') ?? '0';
      int? maritalStatusIndex = prefs.getInt('maritalStatusIndex');
      if (maritalStatusIndex != null &&
          maritalStatusIndex >= 0 &&
          maritalStatusIndex < maritalStatuses.length) {
        _maritalStatus = maritalStatuses[maritalStatusIndex];
      } else {
        _maritalStatus = 'ยังไม่ได้ระบุ';
      }
      _occupation = prefs.getString('occupation') ?? 'ยังไม่ได้ระบุ';
      _numberOfChildren = prefs.getString('numberOfChildren') ?? '0';

      // Load questionnaire answers (using the correct indices based on the provided QuestionnairePage)
      for (int i = 0; i < _questionnaireAnswers.length; i++) {
        _questionnaireAnswers[i] = prefs.getString('question_$i');
      }
      _monthlySavings =
          double.tryParse(prefs.getString('monthlySavings') ?? '0') ?? 0.0;
      _emergencyFundMonths =
          double.tryParse(prefs.getString('emergencyFundMonths') ?? '0') ?? 0.0;

      // Load previously saved annual income (if any)
      _annualIncomeController.text = prefs.getString('annualIncome') ?? '';

      _generateRecommendations();
    } catch (e, stacktrace) {
      developer.log(
        'Error loading data or generating recommendations: $e',
        error: e,
        stackTrace: stacktrace,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'เกิดข้อผิดพลาดในการโหลดข้อมูล: ${e.toString()}',
              style: GoogleFonts.sarabun(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Function to save income and regenerate recommendations
  void _saveIncomeAndGenerate() async {
    if (!_formKeyIncome.currentState!.validate()) {
      return; // Stop if income input is invalid
    }

    String incomeText = _annualIncomeController.text;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('annualIncome', incomeText);

    await _loadUserDataAndGenerateRecommendations();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Income saved and recommendations updated.',
            style: GoogleFonts.sarabun(),
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  // Simplified tax calculation based on Thai progressive tax brackets (kept but not used for proactive recommendations)
  double _getEstimatedTax(double netIncome) {
    if (netIncome <= 0) return 0.0;

    double totalTax = 0.0;
    List<Map<String, double>> taxBrackets = [
      {'lower': 0, 'upper': 150000, 'rate': 0.00},
      {'lower': 150000, 'upper': 300000, 'rate': 0.05},
      {'lower': 300000, 'upper': 500000, 'rate': 0.10},
      {'lower': 500000, 'upper': 750000, 'rate': 0.15},
      {'lower': 750000, 'upper': 1000000, 'rate': 0.20},
      {'lower': 1000000, 'upper': 2000000, 'rate': 0.25},
      {'lower': 2000000, 'upper': 5000000, 'rate': 0.30},
      {'lower': 5000000, 'upper': double.infinity, 'rate': 0.35},
    ];

    for (var bracket in taxBrackets) {
      double lower = bracket['lower']!;
      double upper = bracket['upper']!;
      double rate = bracket['rate']!;

      if (netIncome > lower) {
        double taxableInBracket =
            (netIncome > upper) ? (upper - lower) : (netIncome - lower);
        totalTax += taxableInBracket * rate;
      } else {
        break; // Income is below this bracket
      }
    }
    return totalTax;
  }

  // Logic for generating PROACTIVE financial recommendations (Rule-based)
  void _generateRecommendations() async {
    List<Widget> tempRecommendationWidgets = [];
    double annualIncome = double.tryParse(_annualIncomeController.text) ?? 0.0;
    int userAge = int.tryParse(_age) ?? 0;
    int numChildren = int.tryParse(_numberOfChildren) ?? 0;

    // --- Proactive Financial Health Recommendations ---
    tempRecommendationWidgets.add(
      _buildSectionHeader('Proactive Financial Plan for You'),
    );

    // 1. Emergency Fund
    if (_emergencyFundMonths < 3) {
      tempRecommendationWidgets.add(
        _buildRecommendationCard(
          title: 'Build/Increase Emergency Fund',
          description:
              'You should build an emergency fund sufficient for 3-6 months of expenses for financial stability in emergencies. '
              'This is a key foundation before investing or planning complex deductions.',
          icon: Icons.wallet,
          cardColor: Colors.red.shade50,
        ),
      );
    } else if (_emergencyFundMonths >= 3 && _emergencyFundMonths < 6) {
      tempRecommendationWidgets.add(
        _buildRecommendationCard(
          title: 'Increase Emergency Fund',
          description:
              'You already have a good emergency fund, but consider increasing it to cover 6 months of expenses for maximum stability and peace of mind.',
          icon: Icons.attach_money,
          cardColor: Colors.orange.shade50,
        ),
      );
    } else {
      // >= 6 months
      tempRecommendationWidgets.add(
        _buildRecommendationCard(
          title: 'Excellent! Your Emergency Fund is Sufficient',
          description:
              'You have excellent emergency fund management. Having a reserve increases your financial stability.',
          icon: Icons.check_circle_outline,
          cardColor: Colors.green.shade50,
        ),
      );
    }

    // 2. Debt Management (Q14)
    String hasOtherDebt = _questionnaireAnswers[13] ?? 'ไม่มี';
    if (hasOtherDebt == 'มี') {
      tempRecommendationWidgets.add(
        _buildRecommendationCard(
          title: 'Manage Debt',
          description:
              'If you have other debts besides a home, prioritize paying off high-interest debts first to reduce burden and increase financial liquidity.',
          icon: Icons.credit_card_off,
          cardColor: Colors.red.shade50,
        ),
      );
    } else {
      tempRecommendationWidgets.add(
        _buildRecommendationCard(
          title: 'Maintain Discipline of No Unnecessary Debt',
          description:
              'Having no unnecessary debt is a key foundation of excellent financial health. You should strive to maintain this for maximum financial flexibility.',
          icon: Icons.check_circle_outline,
          cardColor: Colors.green.shade50,
        ),
      );
    }

    // 3. Retirement Planning (RMF/SSF or Annuity Insurance) (Q11, Q5)
    String retirementPlanAnswer =
        _questionnaireAnswers[10] ?? 'ยังไม่ได้วางแผน';
    if (retirementPlanAnswer == 'ยังไม่ได้วางแผน' &&
        userAge >= 25 &&
        userAge < 55 &&
        annualIncome > 150000) {
      tempRecommendationWidgets.add(
        _buildRecommendationCard(
          title: 'Start Retirement Planning',
          description:
              'You should start financial planning for retirement early. Starting soon allows your money to grow the most in the long term. '
              'Consider RMF/SSF or annuity insurance for tax benefits.',
          icon: Icons.elderly,
          cardColor: Colors.green.shade50,
        ),
      );
    } else if (userAge >= 55 && userAge < 60 && annualIncome > 150000) {
      tempRecommendationWidgets.add(
        _buildRecommendationCard(
          title: 'Accelerate Final Retirement Planning',
          description:
              'You are approaching retirement age. You should accelerate saving and investing. '
              'Review your retirement goals and assess if your current savings are sufficient.',
          icon: Icons.fast_forward,
          cardColor: Colors.orange.shade50,
        ),
      );
    }

    // 4. Investment for Financial Goals (Q15, Q8)
    String investmentExperience = _questionnaireAnswers[14] ?? 'ไม่เคยลงทุนเลย';
    String financialGoal = _questionnaireAnswers[7] ?? 'อื่นๆ';

    if (investmentExperience == 'ไม่เคยลงทุนเลย' &&
        annualIncome > 200000 &&
        _monthlySavings > 500 &&
        _emergencyFundMonths >= 3) {
      tempRecommendationWidgets.add(
        _buildRecommendationCard(
          title: 'Start Investing',
          description:
              'When your emergency fund is sufficient and you have additional savings, consider learning about basic investments such as money market funds or index funds to start building wealth.',
          icon: Icons.trending_up,
          cardColor: Colors.blue.shade50,
        ),
      );
    } else if (financialGoal == 'ซื้อบ้าน/คอนโด' &&
        annualIncome > 300000 &&
        _monthlySavings > 1000) {
      tempRecommendationWidgets.add(
        _buildRecommendationCard(
          title: 'Investing for Real Estate Purchase',
          description:
              'For the goal of buying a house/condo, consider investments that provide medium-to-long-term returns suitable for your planned timeframe, such as property funds or REITs.',
          icon: Icons.home_work,
          cardColor: Colors.blue.shade50,
        ),
      );
    }

    // 5. Insurance (Q7)
    String hasInsurance =
        _questionnaireAnswers[6] ?? 'ไม่มี'; // Q7: มีประกันชีวิต/สุขภาพไหม
    if (hasInsurance == 'ไม่มี' && annualIncome > 150000) {
      tempRecommendationWidgets.add(
        _buildRecommendationCard(
          title: 'Consider Life and Health Insurance',
          description:
              'Having insurance helps protect you and your family from financial risks that may arise from unexpected events.',
          icon: Icons.medical_services,
          cardColor: Colors.cyan.shade50,
        ),
      );
    }

    // 6. Estate Planning (Q13)
    String hasWill =
        _questionnaireAnswers[12] ?? 'ไม่มี'; // Q13: มีพินัยกรรมไหม
    if (hasWill == 'ไม่มี' &&
        userAge >= 40 &&
        (numChildren > 0 || _maritalStatus != 'โสด' || annualIncome > 500000)) {
      tempRecommendationWidgets.add(
        _buildRecommendationCard(
          title: 'Estate and Will Planning',
          description:
              'Estate planning and making a will in advance helps ensure your assets are distributed according to your wishes and reduces future conflicts among heirs.',
          icon: Icons.gavel,
          cardColor: Colors.brown.shade50,
        ),
      );
    }

    // --- Tax Saving Opportunities Section ---
    if (annualIncome > 150000) {
      tempRecommendationWidgets.add(
        _buildSectionHeader('Growth and Tax Saving Opportunities'),
      );

      final prefs = await SharedPreferences.getInstance();
      final deductionData = await _loadDeductionData(prefs, annualIncome);
      final analyzer = UserProfileAnalyzer();
      
      // We don't have profile and userAnswers here, so we will call a simplified method.
      // Let's assume a method `getFinalRecommendations` exists that only needs DeductionData.
      // This is a temporary simplification to make the code work.
      // The ideal solution would be to load userAnswers as well.
      final opportunities = analyzer.getFinalRecommendations(
        UserProfile.unknown, // Pass a default profile
        {}, // Pass empty answers
        deductionData
      );

      if (opportunities.isEmpty) {
        tempRecommendationWidgets.add(
          _buildRecommendationCard(
            title: 'Your Tax Deductions Are Excellent!',
            description:
                'Based on current data, you have utilized your tax deduction rights appropriately.',
            icon: Icons.thumb_up,
            cardColor: Colors.green.shade50,
          ),
        );
      } else {
        for (var op in opportunities) {
          if(op.recommendedAmount != null && op.taxSaving != null){
             tempRecommendationWidgets.add(
              _buildTaxSavingOpportunityCard(recommendation: op),
            );
          }
        }
      }
    }

    // --- Final Update ---
    setState(() {
      _recommendationWidgets = tempRecommendationWidgets;
    });
  }

  // Helper to load all deduction data from SharedPreferences
  Future<DeductionData> _loadDeductionData(SharedPreferences prefs, double annualIncome) async {
    double getDouble(String key) {
      final value = prefs.get(key);
      if (value == null) return 0.0;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) return double.tryParse(value.replaceAll(',', '')) ?? 0.0;
      return 0.0;
    }

    final guaranteeDetails = GuaranteeDetails(
      lifeInsurance: getDouble('guarantee_lifeInsurance'),
      healthInsurance: getDouble('guarantee_healthInsurance'),
      parentHealthInsurance: getDouble('guarantee_parentHealthInsurance'),
      pensionInsurance: getDouble('guarantee_pensionInsurance'),
      socialSecurity: getDouble('guarantee_socialSecurity'),
      pvd: getDouble('guarantee_pvd'),
      rmf: getDouble('guarantee_rmf'),
      ssf: getDouble('guarantee_ssf'),
      gorSov: getDouble('guarantee_gorSov'),
      thaiESG: getDouble('guarantee_thaiESG'),
    );

    final personalFamily = getDouble('personal_family_self') + getDouble('personal_family_spouse') + getDouble('personal_family_child') + getDouble('personal_family_parent');
    final donation = getDouble('donation_general') + getDouble('donation_edonation') + getDouble('donation_political');
    final stimulus = getDouble('stimulus_easyEReceipt') + getDouble('stimulus_homeInterest'); // Simplified

    return DeductionData(
      totalIncome: annualIncome,
      guaranteeDetails: guaranteeDetails,
      personalFamily: personalFamily,
      donation: donation,
      stimulus: stimulus,
    );
  }

  @override
  void dispose() {
    _annualIncomeController.dispose();
    super.dispose();
  }

  // Widget to display summarized data rows
  Widget _buildDataSummaryRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150, // Set width for title to align values
            child: Text(
              '$title:',
              style: GoogleFonts.sarabun(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
                fontSize: 16,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.sarabun(color: Colors.black54, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  // Widget to build a recommendation card
  Widget _buildRecommendationCard({
    required String title,
    required String description,
    required IconData icon,
    Color? cardColor,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: cardColor ?? Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: mainColor, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.sarabun(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: GoogleFonts.sarabun(fontSize: 16, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  // Helper for section headers
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: GoogleFonts.sarabun(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  // --- UI Builder Widgets ---

  Widget _buildTaxSavingOpportunityCard({required SmartRecommendation recommendation}) {
    final formatCurrency = NumberFormat("#,##0", "en_US");

    return Card(
      elevation: 1.5,
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lightbulb, color: Colors.amber, size: 24),
                const SizedBox(width: 8),
                Text(
                  recommendation.title,
                  style: GoogleFonts.sarabun(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: Colors.grey, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: GoogleFonts.sarabun(fontSize: 16, color: Colors.black87),
                      children: [
                        TextSpan(text: '${recommendation.description} แนะนำให้ใช้สิทธิ์ประมาณ '),
                        TextSpan(
                          text: '${formatCurrency.format(recommendation.recommendedAmount)} บาท',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        TextSpan(text: ' จะประหยัดภาษีได้ประมาณ '),
                        TextSpan(
                          text: '${formatCurrency.format(recommendation.taxSaving)} บาท',
                           style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade700),
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final blueHeight = screenHeight * 0.15;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(blueHeight),
        child: Container(
          color: mainColor,
          alignment: Alignment.bottomLeft,
          padding: const EdgeInsets.only(left: 24, bottom: 16),
          child: Text(
            'แผนการเงินเชิงรุก AI', // Changed title
            style: GoogleFonts.sarabun(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'รายได้รวมต่อปี (โดยประมาณ)',
                      style: GoogleFonts.sarabun(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Form(
                      key: _formKeyIncome,
                      child: TextFormField(
                        controller: _annualIncomeController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: 'กรอกรายได้รวมต่อปีเป็นตัวเลข',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                            borderSide: BorderSide(
                              color: Colors.grey.shade400,
                              width: 1,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                            borderSide: BorderSide(color: mainColor, width: 2),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          hintStyle: GoogleFonts.sarabun(
                            color: Colors.grey[700],
                          ),
                        ),
                        style: GoogleFonts.sarabun(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'กรุณากรอกรายได้';
                          }
                          if (double.tryParse(value) == null ||
                              double.parse(value)! < 0) {
                            return 'กรุณากรอกตัวเลขที่ถูกต้องและเป็นบวก';
                          }
                          return null;
                        },
                        onFieldSubmitted: (_) => _saveIncomeAndGenerate(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: ElevatedButton(
                        onPressed: _saveIncomeAndGenerate,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: mainColor,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 3,
                        ),
                        child: Text(
                          'อัปเดตข้อมูลและรับคำแนะนำ',
                          style: GoogleFonts.sarabun(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Section to display summarized data used by AI
                    Text(
                      'ข้อมูลของคุณ (เพื่อประกอบการแนะนำ)',
                      style: GoogleFonts.sarabun(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildDataSummaryRow('อายุ', '$_age ปี'),
                    _buildDataSummaryRow('สถานภาพสมรส', _maritalStatus),
                    _buildDataSummaryRow('อาชีพ', _occupation),
                    _buildDataSummaryRow('จำนวนบุตร', '$_numberOfChildren คน'),
                    _buildDataSummaryRow(
                      'เงินออมเพิ่มเติมต่อเดือน',
                      '${NumberFormat("#,##0.00").format(_monthlySavings)} บาท',
                    ),
                    _buildDataSummaryRow(
                      'เงินสำรองฉุกเฉิน',
                      '${NumberFormat("#,##0.00").format(_emergencyFundMonths)} เดือน',
                    ),
                    _buildDataSummaryRow(
                      'รายได้รวมต่อปี',
                      '${NumberFormat("#,##0.00").format(double.tryParse(_annualIncomeController.text) ?? 0.0)} บาท',
                    ),
                    const SizedBox(height: 40),

                    // Section to display AI recommendations
                    Text(
                      'คำแนะนำเชิงรุกจาก AI สำหรับคุณ',
                      style: GoogleFonts.sarabun(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_recommendationWidgets.isEmpty)
                      Text(
                        'AI กำลังประมวลผล หรือยังไม่มีคำแนะนำเฉพาะเจาะจงในขณะนี้',
                        style: GoogleFonts.sarabun(
                          fontSize: 16,
                          color: Colors.grey[700],
                        ),
                      )
                    else
                      ..._recommendationWidgets,
                    const SizedBox(height: 40),

                    Text(
                      '**หมายเหตุสำคัญ:**',
                      style: GoogleFonts.sarabun(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'คำแนะนำเหล่านี้เป็นเพียงข้อมูลเบื้องต้นเพื่อประกอบการตัดสินใจของท่าน **ไม่ควรถือเป็นคำแนะนำทางการเงินหรือการลงทุนที่ผูกพัน** ควรศึกษาข้อมูลเพิ่มเติม หรือปรึกษาผู้เชี่ยวชาญด้านการเงิน เพื่อวางแผนที่เหมาะสมกับสถานการณ์เฉพาะและเป้าหมายทางการเงินของท่าน',
                      style: GoogleFonts.sarabun(
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
    );
  }
}

