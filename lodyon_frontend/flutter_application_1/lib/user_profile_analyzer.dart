// lib/user_profile_analyzer.dart

import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

// --- DATA STRUCTURES ---

enum UserProfile {
  investor,
  familyCaretaker,
  healthPlanner,
  modernConsumer,
  unknown
}

enum RecommendationType { opportunity, goodPoint, caution }

const Map<UserProfile, String> userProfileNames = {
  UserProfile.investor: 'นักลงทุน',
  UserProfile.familyCaretaker: 'ผู้ดูแลครอบครัว',
  UserProfile.healthPlanner: 'คนรักสุขภาพและการวางแผน',
  UserProfile.modernConsumer: 'นักช้อปยุคใหม่',
  UserProfile.unknown: 'ผู้ใช้งานทั่วไป',
};

const Map<RecommendationType, String> recommendationTitles = {
  RecommendationType.opportunity: '💡 โอกาสเติบโต',
  RecommendationType.goodPoint: '⭐ ทำได้ดีแล้ว',
  RecommendationType.caution: '⚠️ ข้อควรระวัง',
};

// --- NEW CENTRALIZED DATA MODELS ---

class GuaranteeDetails {
  final double lifeInsurance;
  final double healthInsurance;
  final double parentHealthInsurance;
  final double pensionInsurance;
  final double socialSecurity;
  final double pvd;
  final double rmf;
  final double ssf;
  final double gorSov; // กองทุนการออมแห่งชาติ
  final double thaiESG; // กองทุนรวมไทยเพื่อความยั่งยืน
  
  // This getter calculates the final, rule-compliant total deduction for this category.
  double get totalDeduction {
      // 1. Health insurance is capped at 25,000
      final cappedHealthInsurance = healthInsurance.clamp(0.0, 25000.0);

      // 2. Life insurance + capped health insurance is capped at 100,000
      final lifeAndHealthDeduction = (lifeInsurance + cappedHealthInsurance).clamp(0.0, 100000.0);
      
      // 3. Parent's health insurance is capped
      final parentHealthDeduction = parentHealthInsurance.clamp(0.0, 15000.0);
      
      // 4. Social security is capped
      final socialSecurityDeduction = socialSecurity.clamp(0.0, 9000.0);

      // 5. Thai ESG is capped
      final thaiESGDeduction = thaiESG.clamp(0.0, 100000.0);
      
      // 6. GorSov is capped
      final gorSovDeduction = gorSov.clamp(0.0, 30000.0);

      // 7. Pension-related funds have a combined cap of 500,000
      final pensionGroupTotal = (pensionInsurance + pvd + rmf + ssf).clamp(0.0, 500000.0);

      return lifeAndHealthDeduction +
             parentHealthDeduction +
             socialSecurityDeduction +
             pensionGroupTotal +
             gorSovDeduction +
             thaiESGDeduction;
  }


  GuaranteeDetails({
    this.lifeInsurance = 0.0,
    this.healthInsurance = 0.0,
    this.parentHealthInsurance = 0.0,
    this.pensionInsurance = 0.0,
    this.socialSecurity = 0.0,
    this.pvd = 0.0,
    this.rmf = 0.0,
    this.ssf = 0.0,
    this.gorSov = 0.0,
    this.thaiESG = 0.0,
  });
}

class SmartRecommendation {
  final RecommendationType type;
  final String title;
  final String? description;
  final double? recommendedAmount;
  final double? taxSaving;

  SmartRecommendation({
    required this.type,
    required this.title,
    this.description,
    this.recommendedAmount,
    this.taxSaving,
  });
}

class DeductionData {
  final double personalFamily;
  final GuaranteeDetails? guaranteeDetails;
  final double donation;
  final double stimulus;
  final double totalIncome;
  final int? userTypeId;

  DeductionData({
    this.personalFamily = 0.0,
    this.guaranteeDetails,
    this.donation = 0.0,
    this.stimulus = 0.0,
    this.totalIncome = 0.0,
    this.userTypeId,
  });
}

// --- CONSTANTS ---

class TaxCeilings {
  static const double personal = 60000;
  static const double lifeInsurance = 100000; // เพดานรวม ประกันชีวิต + สุขภาพ
  static const double healthInsurance = 25000; // เพดานย่อย ประกันสุขภาพตนเอง
  static const double parentHealthInsurance = 15000; // *** ADD THIS NEW CONSTANT ***
  static const double socialSecurity = 9000;
  static const double pensionInsurance = 100000;
  static const double pvd = 500000;
  static const double rmf = 500000;
  static const double ssf = 200000;
  static const double easyEReceipt = 50000;
  static const double child = 30000;
  static const double parent = 30000;
  static const double rmfForHighEarners = 1000000; // Added for the new logic
}


// --- ANALYZER CLASS ---

class UserProfileAnalyzer {
  
  UserProfile analyze(Map<String, String?> userAnswers) {
    Map<UserProfile, int> scores = {
      UserProfile.investor: 0,
      UserProfile.familyCaretaker: 0,
      UserProfile.healthPlanner: 0,
      UserProfile.modernConsumer: 0,
    };

    // --- Re-balanced Scoring Rules ---

    // Modern Consumer: Focus on direct actions. Each gets a strong weight.
    if (userAnswers['question_0'] == 'เคย') scores[UserProfile.modernConsumer] = scores[UserProfile.modernConsumer]! + 2;
    if (userAnswers['question_1'] == 'เคย') scores[UserProfile.modernConsumer] = scores[UserProfile.modernConsumer]! + 2;

    // Investor: Weight actual holdings more than plans.
    if (userAnswers['question_4'] == 'เคย') scores[UserProfile.investor] = scores[UserProfile.investor]! + 2; // Has RMF/SSF
    if (userAnswers['question_14'] == 'มี') scores[UserProfile.investor] = scores[UserProfile.investor]! + 2; // Has PVD
    if (userAnswers['question_13'] == 'วางแผนแล้ว') scores[UserProfile.investor] = scores[UserProfile.investor]! + 1; // Has a plan
    if (userAnswers['question_17']?.contains('ลงทุน') ?? false) scores[UserProfile.investor] = scores[UserProfile.investor]! + 1; // Has experience

    // Health & Planner: Weight having insurance and a good emergency fund.
    if (userAnswers['question_6'] == 'ใช่') scores[UserProfile.healthPlanner] = scores[UserProfile.healthPlanner]! + 2; // Has Insurance
    final double emergencyMonths = double.tryParse(userAnswers['emergencyFundMonths'] ?? '0') ?? 0;
    if (emergencyMonths >= 3) scores[UserProfile.healthPlanner] = scores[UserProfile.healthPlanner]! + 2; // Has 3+ months emergency fund
    
    // Family Caretaker: Each is a strong indicator.
    if (userAnswers['question_7'] == 'มี') scores[UserProfile.familyCaretaker] = scores[UserProfile.familyCaretaker]! + 2; // Has child
    if (userAnswers['question_8'] == 'มี') scores[UserProfile.familyCaretaker] = scores[UserProfile.familyCaretaker]! + 2; // Has parent
    if (userAnswers['question_9'] == 'ไม่มีรายได้') scores[UserProfile.familyCaretaker] = scores[UserProfile.familyCaretaker]! + 1; // Spouse with no income

    var sortedScores = scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    if (sortedScores.first.value > 0) {
      return sortedScores.first.key;
    }
    return UserProfile.unknown;
  }

  // --- NEW: Initial Recommendations (before deduction entry) ---
  Future<List<SmartRecommendation>> getInitialRecommendations(
    UserProfile profile, Map<String, String?> userAnswers, double totalIncome) async {
    final prefs = await SharedPreferences.getInstance();
    final age = int.tryParse(prefs.getString('age') ?? '') ?? 0;
    final occupation = prefs.getString('occupation') ?? '';
    final maritalStatus = prefs.getString('maritalStatus') ?? '';
    final numberOfChildren = int.tryParse(prefs.getString('numberOfChildren') ?? '0') ?? 0;

    List<SmartRecommendation> recs = [];

    // วิเคราะห์จากโปรไฟล์
    if (age > 0 && age < 25) {
      recs.add(SmartRecommendation(
        type: RecommendationType.opportunity,
        title: 'เริ่มออมเงินและลงทุนตั้งแต่อายุน้อย จะได้เปรียบในระยะยาว',
      ));
    }
    if (occupation.contains('ฟรีแลนซ์')) {
      recs.add(SmartRecommendation(
        type: RecommendationType.opportunity,
        title: 'ฟรีแลนซ์ควรวางแผนภาษีและประกันสังคมให้รอบคอบ',
      ));
    }
    if (maritalStatus == 'สมรส') {
      recs.add(SmartRecommendation(
        type: RecommendationType.opportunity,
        title: 'อย่าลืมตรวจสอบสิทธิ์ลดหย่อนคู่สมรส',
      ));
    }
    if (numberOfChildren > 0) {
      recs.add(SmartRecommendation(
        type: RecommendationType.opportunity,
        title: 'คุณมีลูก $numberOfChildren คน อย่าลืมใช้สิทธิ์ลดหย่อนบุตร',
      ));
    }
    // วิเคราะห์จาก questionnaire (userAnswers)
    if ((userAnswers['monthlySavings'] == null || double.tryParse(userAnswers['monthlySavings']!) == 0)) {
      recs.add(SmartRecommendation(
        type: RecommendationType.opportunity,
        title: 'ลองเริ่มออมเงินประจำเดือน เพื่ออนาคตและสิทธิ์ลดหย่อน RMF/SSF',
      ));
    }
    if (userAnswers['question_6'] != 'ใช่') {
      recs.add(SmartRecommendation(
        type: RecommendationType.opportunity,
        title: 'พิจารณาทำประกันชีวิต/สุขภาพ เพื่อความคุ้มครองและลดหย่อนภาษี',
      ));
    }
    if (userAnswers['question_7'] == 'มี') {
      recs.add(SmartRecommendation(
        type: RecommendationType.opportunity,
        title: 'อย่าลืมใช้สิทธิ์ลดหย่อนบุตร (30,000 บาท/คน)',
      ));
    }
    if (userAnswers['question_8'] == 'มี') {
      recs.add(SmartRecommendation(
        type: RecommendationType.opportunity,
        title: 'อย่าลืมใช้สิทธิ์ลดหย่อนพ่อแม่ (30,000 บาท/คน)',
      ));
    }
    if (userAnswers['question_9'] == 'ไม่มีรายได้') {
      recs.add(SmartRecommendation(
        type: RecommendationType.opportunity,
        title: 'อย่าลืมใช้สิทธิ์ลดหย่อนคู่สมรสไม่มีรายได้ (60,000 บาท)',
      ));
    }
    if (userAnswers['question_0'] == 'ไม่เคย') {
      recs.add(SmartRecommendation(
        type: RecommendationType.opportunity,
        title: 'ปีนี้มีมาตรการกระตุ้นเศรษฐกิจ เช่น Easy e-Receipt, ซ่อมบ้าน/รถจากอุทกภัย, สร้างบ้านใหม่ ฯลฯ ลองตรวจสอบสิทธิ์ของคุณ',
      ));
    }
    // จำกัด 2 ข้อ (เพื่อความกระชับ)
    return recs.take(2).toList();
  }

  // --- ENHANCED FINAL RECOMMENDATIONS ---
  List<SmartRecommendation> getFinalRecommendations(
      UserProfile profile, Map<String, String?> userAnswers, DeductionData deductions) {
    final double totalCurrentDeductions = deductions.personalFamily +
        (deductions.guaranteeDetails?.totalDeduction ?? 0.0) +
        deductions.donation +
        deductions.stimulus;

    if (totalCurrentDeductions == 0) {
      return [
        SmartRecommendation(
          type: RecommendationType.opportunity,
          title: 'Please enter your deduction information to receive tailored recommendations.',
        )
      ];
    }

    final double projectedNetIncome = deductions.totalIncome - totalCurrentDeductions;
    if (projectedNetIncome <= 150000) {
      return [
        SmartRecommendation(
          type: RecommendationType.goodPoint,
          title: 'Your net income after deductions is below the taxable threshold, but don’t forget to file your tax return.',
          taxSaving: 0,
        )
      ];
    }

    List<SmartRecommendation> recommendations = [];
    final guaranteeInfo = deductions.guaranteeDetails;
    final double currentTax = _calculateTax(projectedNetIncome);
    final double income = deductions.totalIncome;

    // Helper สำหรับสร้างคำแนะนำที่เหมาะกับฐานรายได้
    void addIfTaxSavingSmart(String label, double max, double used, {String? extra, RecommendationType type = RecommendationType.opportunity}) {
      double remain = (max - used).clamp(0, max);
      if (remain <= 0) return;

      // 1. Determine the ideal usage amount based on income, independent of what's already used.
      double idealUsage = max;
      if (income < 300000) {
        idealUsage = 0; // Not recommended to increase
      } else if (income < 700000) {
        idealUsage = max * 0.5; // Recommend half the ceiling
      }

      // 2. Suggest the difference between the ideal and what's already used.
      // Clamp it to ensure we don't suggest more than what's remaining.
      double suggest = (idealUsage - used).clamp(0, remain);

      if (suggest <= 100) return; // Don't show recommendation for very small amounts

      double newDeduction = totalCurrentDeductions + suggest;
      double newNetIncome = deductions.totalIncome - newDeduction;
      double newTax = _calculateTax(newNetIncome);
      double taxSaving = (currentTax - newTax).clamp(0, double.infinity);
      if (taxSaving > 0) {
        recommendations.add(SmartRecommendation(
          type: type,
          title: '$label${extra != null ? ' $extra' : ''}',
          description: 'Suitable for your income level.',
          recommendedAmount: suggest,
          taxSaving: taxSaving,
        ));
      }
    }

    // 1. Personal Deduction
    addIfTaxSavingSmart('Personal Deduction', TaxCeilings.personal, deductions.personalFamily);
    // 2. Insurance
    if (guaranteeInfo != null) {
      addIfTaxSavingSmart('Life Insurance', TaxCeilings.lifeInsurance, guaranteeInfo.lifeInsurance);
      addIfTaxSavingSmart('Health Insurance', TaxCeilings.healthInsurance, guaranteeInfo.healthInsurance);
      addIfTaxSavingSmart('Parent Health Insurance', TaxCeilings.parentHealthInsurance, guaranteeInfo.parentHealthInsurance);
      // Investment
      double investTotal = guaranteeInfo.rmf + guaranteeInfo.ssf + guaranteeInfo.pvd;
      addIfTaxSavingSmart('RMF/SSF/PVD', TaxCeilings.rmf, investTotal);
    }
    // 3. Donation
    double legalDonationCeiling = deductions.totalIncome * 0.1;
    addIfTaxSavingSmart('Donation', legalDonationCeiling, deductions.donation, extra: '(including general/e-Donation)');
    // 4. Stimulus
    addIfTaxSavingSmart('Easy e-Receipt', 50000, deductions.stimulus);

    // เตือนถ้าใช้เกินเพดาน
    if (guaranteeInfo != null && (guaranteeInfo.healthInsurance + guaranteeInfo.lifeInsurance) > TaxCeilings.lifeInsurance) {
      recommendations.add(SmartRecommendation(
        type: RecommendationType.caution,
        title: 'Combined life and health insurance premiums exceed the 100,000 THB limit.',
        taxSaving: (guaranteeInfo.healthInsurance + guaranteeInfo.lifeInsurance) - TaxCeilings.lifeInsurance,
      ));
    }

    // เรียงลำดับตาม tax saving มากสุดก่อน (caution ขึ้นก่อน)
    recommendations.sort((a, b) {
      if (a.type != b.type) return a.type.index.compareTo(b.type.index);
      return (b.taxSaving ?? 0).compareTo(a.taxSaving ?? 0);
    });
    // จำกัด 4 ข้อสำคัญสุด
    return recommendations.take(4).toList();
  }

  /// Dashboard summary AI (for Home)
  List<SmartRecommendation> getDashboardSummaryRecommendations(DeductionData deductions) {
    // เพดานแต่ละหมวด
    final double maxPersonal = TaxCeilings.personal;
    // Guarantee: รวมเฉพาะที่มีใน TaxCeilings
    final double maxGuarantee = TaxCeilings.lifeInsurance + TaxCeilings.healthInsurance + TaxCeilings.parentHealthInsurance + TaxCeilings.pensionInsurance + TaxCeilings.pvd + TaxCeilings.rmf + TaxCeilings.ssf + TaxCeilings.socialSecurity;
    final double maxDonation = deductions.totalIncome * 0.1;
    final double maxStimulus = 50000.0; // สมมติรวม stimulus ทุกหมวด

    final usedPersonal = deductions.personalFamily;
    final usedGuarantee = deductions.guaranteeDetails?.totalDeduction ?? 0.0;
    final usedDonation = deductions.donation;
    final usedStimulus = deductions.stimulus;

    final totalUsed = usedPersonal + usedGuarantee + usedDonation + usedStimulus;
    final totalMax = maxPersonal + maxGuarantee + maxDonation + maxStimulus;
    final percentUsed = totalMax > 0 ? (totalUsed / totalMax * 100).clamp(0, 100) : 0.0;

    // หาหมวดที่เหลือสิทธิ์มากสุด
    final Map<String, double> remain = {
      'Personal/Family': (maxPersonal - usedPersonal).clamp(0, maxPersonal),
      'Insurance/Investment': (maxGuarantee - usedGuarantee).clamp(0, maxGuarantee),
      'Donation': (maxDonation - usedDonation).clamp(0, maxDonation),
      'Economic Stimulus': (maxStimulus - usedStimulus).clamp(0, maxStimulus),
    };
    final maxRemain = remain.entries.reduce((a, b) => a.value > b.value ? a : b);

    // ประเมินโอกาสประหยัดภาษีเพิ่ม (ถ้าใช้สิทธิ์ครบ)
    final double netIncome = deductions.totalIncome - totalUsed;
    final double netIncomeIfFull = deductions.totalIncome - totalMax;
    final double taxNow = _calculateTax(netIncome);
    final double taxIfFull = _calculateTax(netIncomeIfFull);
    final double taxSaved = (taxNow - taxIfFull).clamp(0, double.infinity);

    List<SmartRecommendation> recs = [];
    recs.add(SmartRecommendation(
      type: RecommendationType.goodPoint,
      title: 'You have used ${percentUsed.toStringAsFixed(1)}% of your maximum deduction rights.',
    ));
    recs.add(SmartRecommendation(
      type: RecommendationType.opportunity,
      title: 'Category with the most remaining deduction: ${maxRemain.key} (${maxRemain.value.toStringAsFixed(0)} THB)',
    ));
    if (taxSaved > 0) {
      recs.add(SmartRecommendation(
        type: RecommendationType.opportunity,
        title: 'If you use all available deductions, you could save an additional ${taxSaved.toStringAsFixed(0)} THB in taxes.',
        taxSaving: taxSaved,
      ));
    }
    return recs;
  }

  double _calculateTax(double income) {
    if (income <= 150000) return 0;
    if (income <= 300000) return (income - 150000) * 0.05;
    if (income <= 500000) return 7500 + (income - 300000) * 0.10;
    if (income <= 750000) return 27500 + (income - 500000) * 0.15;
    if (income <= 1000000) return 65000 + (income - 750000) * 0.20;
    if (income <= 2000000) return 115000 + (income - 1000000) * 0.25;
    if (income <= 5000000) return 365000 + (income - 2000000) * 0.30;
    return 1265000 + (income - 5000000) * 0.35;
  }
} 