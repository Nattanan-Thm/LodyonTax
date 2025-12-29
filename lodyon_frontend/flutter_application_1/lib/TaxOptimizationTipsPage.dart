import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart'; // For number formatting

class TaxOptimizationTipsPage extends StatelessWidget {
  final double incomeAfterExpenses;
  final double personalFamilyDeduction;
  final double guaranteeDeduction;
  final double donationDeduction;
  final double stimulusDeduction;

  const TaxOptimizationTipsPage({
    Key? key,
    required this.incomeAfterExpenses,
    required this.personalFamilyDeduction,
    required this.guaranteeDeduction,
    required this.donationDeduction,
    required this.stimulusDeduction,
  }) : super(key: key);

  // Constants for tax deductions (simplified, should be based on current tax year rules)
  static const double PERSONAL_ALLOWANCE_MAX = 60000.0; // ค่าลดหย่อนส่วนตัว (fix)
  static const double SPOUSE_ALLOWANCE_MAX = 60000.0; // ค่าลดหย่อนคู่สมรส (ถ้ามี)
  static const double CHILD_ALLOWANCE_PER_CHILD = 30000.0; // ค่าลดหย่อนบุตร
  static const double SOCIAL_SECURITY_MAX = 9000.0; // ประกันสังคม
  static const double LIFE_HEALTH_INSURANCE_MAX = 100000.0; // ประกันชีวิต/สุขภาพ (สูงสุด 100,000)
  static const double HOME_LOAN_INTEREST_MAX = 100000.0; // ดอกเบี้ยกู้ยืมเพื่อที่อยู่อาศัย
  static const double RMF_SSF_MAX_DEDUCTION_CAP = 500000.0; // RMF/SSF รวมกัน (เพดาน 500,000)
  static const double PVD_GPF_MAX_DEDUCTION_CAP = 500000.0; // กองทุนสำรองเลี้ยงชีพ/กบข. (เพดาน 500,000)
  static const double EASY_E_RECEIPT_MAX = 50000.0; // Easy E-Receipt (หรือโครงการที่คล้ายกัน)
  static const double DONATION_MAX_PERCENTAGE = 0.10; // บริจาคทั่วไป (ไม่เกิน 10% ของเงินได้หลังหักค่าใช้จ่ายและค่าลดหย่อนอื่น)

  // ตารางอัตราภาษีเงินได้บุคคลธรรมดาของไทย (เหมือนใน DeductionPage)
  double _calculateEstimatedTax(double taxableIncome) {
    if (taxableIncome <= 0) return 0;
    if (taxableIncome <= 150000) return 0;
    if (taxableIncome <= 300000) return (taxableIncome - 150000) * 0.05;
    if (taxableIncome <= 500000) return 7500 + (taxableIncome - 300000) * 0.10;
    if (taxableIncome <= 750000) return 27500 + (taxableIncome - 500000) * 0.15;
    if (taxableIncome <= 1000000) return 65000 + (taxableIncome - 750000) * 0.20;
    if (taxableIncome <= 2000000) return 115000 + (taxableIncome - 1000000) * 0.25;
    if (taxableIncome <= 5000000) return 365000 + (taxableIncome - 2000000) * 0.30;
    return 1265000 + (taxableIncome - 5000000) * 0.35;
  }

  // Helper to build a recommendation card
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
                Icon(icon, color: const Color(0xFF356859), size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.sarabun(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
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

  // Main logic to generate specific tax optimization tips
  List<Widget> _generateTaxTips() {
    List<Widget> tips = [];

    // Calculate current taxable income BEFORE applying additional tips
    double currentTaxableIncome = incomeAfterExpenses - (
      personalFamilyDeduction +
      guaranteeDeduction +
      donationDeduction +
      stimulusDeduction
    );
    currentTaxableIncome = currentTaxableIncome.clamp(0, double.infinity);

    // Calculate current estimated tax
    double currentEstimatedTax = _calculateEstimatedTax(currentTaxableIncome);

    // ถ้ารายได้สุทธิหลังหัก < 150,000 ให้แสดงข้อความนี้
    if (currentTaxableIncome <= 150000) {
      tips.add(_buildRecommendationCard(
        title: 'Your income is below the tax threshold',
        description: 'Your net income is below the taxable threshold (150,000 THB per year). However, you are still required to file a personal income tax return every year to maintain your tax benefits and avoid future issues.',
        icon: Icons.info_outline,
        cardColor: Colors.yellow.shade50,
      ));
      // ไม่ return ทันที ให้ไปสร้าง tips อื่นๆ ต่อ
    } else if (currentEstimatedTax <= 0) {
      tips.add(_buildRecommendationCard(
        title: 'You do not have any tax payable',
        description: 'Based on the information entered, you do not have any tax payable at this time. This may be because your income is below the threshold or you have fully utilized your deductions. If you wish to plan for the long term, such as retirement, consider RMF/SSF.',
        icon: Icons.check_circle_outline,
        cardColor: Colors.green.shade50,
      ));
      // ไม่ return ทันที ให้ไปสร้าง tips อื่นๆ ต่อ
    }

    tips.add(_buildSectionHeader('Additional Tax Deduction Opportunities for You'));

    // Check for each deduction type that might not be fully utilized
    // 1. Social Security Fund (ประกันสังคม) - If not explicitly stated in DeductionPage, assume 0 or check if it's less than max
    //    For simplicity, assume it's part of PersonalFamily or that user might miss it
    double socialSecurityMaxBenefit = SOCIAL_SECURITY_MAX;
    // Check if user has already claimed social security implicitly (e.g., from personalFamilyDeduction if it's > 60000)
    // Or, more accurately, if you had a dedicated input for it in PersonalFamilyPage.
    // For now, let's assume it's a separate opportunity if currentGuaranteeDeduction doesn't cover it or if user's occupation implies it.
    // This part would ideally need more detailed input about 'social security paid'
    // As it's usually part of personal allowance, this might be redundant if PersonalFamilyPage covers it.
    // Let's focus on other deductions first.

    // 2. Life/Health Insurance (เบี้ยประกันชีวิต/สุขภาพ)
    double remainingLifeHealthDeduction = LIFE_HEALTH_INSURANCE_MAX - guaranteeDeduction;
    if (remainingLifeHealthDeduction > 0 && currentTaxableIncome > 0) {
      double potentialDeduction = remainingLifeHealthDeduction.clamp(0.0, currentTaxableIncome);
      double simulatedTaxableIncome = (currentTaxableIncome - potentialDeduction).clamp(0.0, double.infinity);
      double taxSaving = (currentEstimatedTax - _calculateEstimatedTax(simulatedTaxableIncome)).clamp(0.0, double.infinity);

      if (taxSaving > 0) {
        tips.add(_buildRecommendationCard(
          title: 'Life/Health Insurance Premium',
          description: 'You can still claim a tax deduction for life and health insurance premiums up to ${NumberFormat("#,##0.00").format(potentialDeduction)} THB '
                       '(total paid not exceeding ${NumberFormat("#,##0.00").format(LIFE_HEALTH_INSURANCE_MAX)} THB). '
                       'This may help you **save approximately ${NumberFormat("#,##0.00").format(taxSaving)} THB in taxes**. Besides the deduction, it also provides personal protection.',
          icon: Icons.health_and_safety,
          cardColor: Colors.blue.shade50,
        ));
      }
    }

    // 3. RMF / SSF (กองทุนรวมเพื่อการเลี้ยงชีพ/ออม)
    // This needs actual assessable income (income before all deductions, or specific types of income)
    // For simplicity, let's use incomeAfterExpenses as a proxy for assessable income *portion*.
    double maxRmfSsfFromIncome = incomeAfterExpenses * 0.30;
    double potentialRmfSsf = (maxRmfSsfFromIncome < RMF_SSF_MAX_DEDUCTION_CAP) ? maxRmfSsfFromIncome : RMF_SSF_MAX_DEDUCTION_CAP;
    // Assuming RMF/SSF is part of 'GuaranteePage' if user inputs it.
    // If not, it's an opportunity. For this page, we assume guaranteeDeduction does NOT include RMF/SSF
    // unless explicitly passed or checked. Let's make it a general recommendation.

    // To check if RMF/SSF was already utilized, we'd need more specific data from GuaranteePage.
    // For a simple AI recommendation, if the user has a high income and current tax, suggest it.
    if (incomeAfterExpenses > 300000 && currentEstimatedTax > 10000) { // High enough income and tax to make RMF/SSF attractive
      double potentialDeduction = potentialRmfSsf.clamp(0.0, currentTaxableIncome);
      double simulatedTaxableIncome = (currentTaxableIncome - potentialDeduction).clamp(0.0, double.infinity);
      double taxSaving = (currentEstimatedTax - _calculateEstimatedTax(simulatedTaxableIncome)).clamp(0.0, double.infinity);

      if (taxSaving > 0) {
        tips.add(_buildRecommendationCard(
          title: 'RMF / SSF for Retirement Planning and Tax Deduction',
          description: 'Consider investing in RMF or SSF for your retirement future. '
                       'You can claim a deduction up to ${NumberFormat("#,##0.00").format(RMF_SSF_MAX_DEDUCTION_CAP)} THB or 30% of your income (whichever is lower). '
                       'This may help you **save approximately ${NumberFormat("#,##0.00").format(taxSaving)} THB in taxes**. It also helps build long-term saving discipline.',
          icon: Icons.trending_up,
          cardColor: Colors.orange.shade50,
        ));
      }
    }

    // 4. Home Loan Interest (ดอกเบี้ยเงินกู้เพื่อที่อยู่อาศัย)
    // This needs to know if user has a home loan. DeductionPage passes `guaranteeDeduction`.
    // It's ambiguous if guaranteeDeduction includes home loan.
    // For a more precise tip, you need a specific input for home loan interest.
    // Let's make a general suggestion if tax is high and user might have a home.
    if (currentEstimatedTax > 10000 && incomeAfterExpenses > 400000) { // Assume higher income might imply home ownership
      double potentialDeduction = HOME_LOAN_INTEREST_MAX.clamp(0.0, currentTaxableIncome);
      double simulatedTaxableIncome = (currentTaxableIncome - potentialDeduction).clamp(0.0, double.infinity);
      double taxSaving = (currentEstimatedTax - _calculateEstimatedTax(simulatedTaxableIncome)).clamp(0.0, double.infinity);

      if (taxSaving > 0) {
        tips.add(_buildRecommendationCard(
          title: 'Home Loan Interest',
          description: 'If you have a mortgage for a house or condo, don’t forget to claim the interest paid for a tax deduction. '
                       'Up to ${NumberFormat("#,##0.00").format(HOME_LOAN_INTEREST_MAX)} THB. '
                       'This may help you **save approximately ${NumberFormat("#,##0.00").format(taxSaving)} THB in taxes**.',
          icon: Icons.house_siding,
          cardColor: Colors.teal.shade50,
        ));
      }
    }


    // 5. Easy E-Receipt (โครงการกระตุ้นเศรษฐกิจ)
    // This is time-sensitive (specific tax years). For general advice, assume it exists.
    double remainingStimulusDeduction = EASY_E_RECEIPT_MAX - stimulusDeduction;
    if (remainingStimulusDeduction > 0 && currentTaxableIncome > 0) {
      double potentialDeduction = remainingStimulusDeduction.clamp(0.0, currentTaxableIncome);
      double simulatedTaxableIncome = (currentTaxableIncome - potentialDeduction).clamp(0.0, double.infinity);
      double taxSaving = (currentEstimatedTax - _calculateEstimatedTax(simulatedTaxableIncome)).clamp(0.0, double.infinity);

      if (taxSaving > 0) {
        tips.add(_buildRecommendationCard(
          title: 'Easy E-Receipt Project (or other government programs)',
          description: 'Check for government tax deduction programs such as Easy E-Receipt, which allow you to deduct purchases of goods and services. '
                       'Up to ${NumberFormat("#,##0.00").format(EASY_E_RECEIPT_MAX)} THB (subject to program conditions). '
                       'This may help you **save approximately ${NumberFormat("#,##0.00").format(taxSaving)} THB in taxes**.',
          icon: Icons.receipt_long,
          cardColor: Colors.purple.shade50,
        ));
      }
    }

    // 6. Donation (บริจาค)
    // Donation has a cap of 10% of net income after other deductions (excluding other donations)
    double maxDonationAllowable = currentTaxableIncome * DONATION_MAX_PERCENTAGE;
    double remainingDonationOpportunity = (maxDonationAllowable - donationDeduction).clamp(0.0, double.infinity);

    if (remainingDonationOpportunity > 0 && currentTaxableIncome > 0) {
      double potentialDeduction = remainingDonationOpportunity.clamp(0.0, currentTaxableIncome);
      double simulatedTaxableIncome = (currentTaxableIncome - potentialDeduction).clamp(0.0, double.infinity);
      double taxSaving = (currentEstimatedTax - _calculateEstimatedTax(simulatedTaxableIncome)).clamp(0.0, double.infinity);

      if (taxSaving > 0) {
        tips.add(_buildRecommendationCard(
          title: 'Donation for Tax Deduction',
          description: 'If you are charitable, you can donate to certified charitable organizations for a tax deduction. '
                       'General donations can be deducted up to 10% of net income after expenses and other deductions. '
                       'Some types, such as education, sports, social, or public health, can be deducted at 2 times the actual amount paid (but not exceeding 10% of net income after deductions). '
                       'This may help you **save approximately ${NumberFormat("#,##0.00").format(taxSaving)} THB in taxes**.',
          icon: Icons.volunteer_activism,
          cardColor: Colors.pink.shade50,
        ));
      }
    }

    // If no specific tips generated but still taxable income
    if (tips.isEmpty && currentEstimatedTax > 0) {
      tips.add(_buildRecommendationCard(
        title: 'You have used your tax deductions excellently!',
        description: 'Based on the information provided and your tax payable, you have efficiently utilized available tax deductions. '
                     'If you wish to further reduce your tax burden, consider long-term financial planning, such as investing in assets with future tax benefits.',
        icon: Icons.star,
        cardColor: Colors.lightGreen.shade50,
      ));
    } else if (tips.isEmpty) {
        tips.add(_buildRecommendationCard(
        title: 'No additional tax deduction tips at this time',
        description: 'Based on the information received, the AI does not have any specific additional tax deduction recommendations at this moment. '
                     'However, you can explore other types of deductions or consult a professional for further advice.',
        icon: Icons.lightbulb_outline,
        cardColor: Colors.grey.shade50,
      ));
    }


    return tips;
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
          color: const Color(0xFF356859),
          alignment: Alignment.bottomLeft,
          padding: const EdgeInsets.only(left: 24, bottom: 16),
          child: Text(
            'Additional Tax Deduction Tips',
            style: GoogleFonts.sarabun(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Based on your income (${NumberFormat("#,##0.00").format(incomeAfterExpenses)} THB) and the deductions you have entered (${NumberFormat("#,##0.00").format(personalFamilyDeduction + guaranteeDeduction + donationDeduction + stimulusDeduction)} THB), '
              'here are some tips to help you plan your tax deductions more effectively:',
              style: GoogleFonts.sarabun(fontSize: 16, color: Colors.black87),
            ),
            const SizedBox(height: 20),
            ..._generateTaxTips(), // Display the generated tips
            const SizedBox(height: 30),
            Text(
              '**Note:**',
              style: GoogleFonts.sarabun(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'The above information and recommendations are only estimates and do not take into account all tax conditions, '
              'such as the classification of income types, changes in tax laws, or other complex benefits. '
              'Please consult a tax professional for accurate and legally compliant planning.',
              style: GoogleFonts.sarabun(fontSize: 14, color: Colors.black54),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}