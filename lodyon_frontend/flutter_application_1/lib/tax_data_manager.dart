import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TaxSummaryData {
  final double grossIncome;
  final double netIncomeAfterStandardDeduction;
  final double totalDeduction;
  final double netTaxableIncome;
  final double taxPayable;
  final Map<String, double> pieDataMap;

  TaxSummaryData({
    this.grossIncome = 0.0,
    this.netIncomeAfterStandardDeduction = 0.0,
    this.totalDeduction = 0.0,
    this.netTaxableIncome = 0.0,
    this.taxPayable = 0.0,
    Map<String, double>? pieDataMap,
  }) : pieDataMap = pieDataMap ?? {};

  factory TaxSummaryData.placeholder() => TaxSummaryData();
}

class TaxDataManager extends ChangeNotifier {
  TaxSummaryData _summaryData = TaxSummaryData.placeholder();
  bool _isLoading = false;

  TaxSummaryData get summaryData => _summaryData;
  bool get isLoading => _isLoading;

  TaxDataManager() {
    loadData();
  }

  Future<void> loadData() async {
    _isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();

    final grossIncome = _flexibleGetDouble(prefs, 'grossIncome');
    if (grossIncome <= 0) {
      _summaryData = TaxSummaryData.placeholder();
      _isLoading = false;
      notifyListeners();
      return;
    }

    final netIncome = _flexibleGetDouble(prefs, 'netIncomeAfterStandardDeduction');
    final totalDeduction = _flexibleGetDouble(prefs, 'totalDeduction');
    final taxPayable = _flexibleGetDouble(prefs, 'taxPayable');

    // Calculate net taxable income
    final netTaxableIncome = (netIncome - totalDeduction).clamp(0.0, double.infinity);

    final personalDeduction = _flexibleGetDouble(prefs, 'personalFamilyDeductionTotal');
    final guaranteeDeduction = _flexibleGetDouble(prefs, 'guaranteeDeductionTotal');
    final donationDeduction = _flexibleGetDouble(prefs, 'donationDeductionTotal');
    final stimulusDeduction = _flexibleGetDouble(prefs, 'stimulusDeductionTotal');

    final Map<String, double> pieData = {
      "Personal/Family": personalDeduction,
      "Insurance/Investment": guaranteeDeduction,
      "Donation": donationDeduction,
      "Economic Stimulus": stimulusDeduction,
    };
    pieData.removeWhere((key, value) => value <= 0);

    _summaryData = TaxSummaryData(
      grossIncome: grossIncome,
      netIncomeAfterStandardDeduction: netIncome,
      totalDeduction: totalDeduction,
      netTaxableIncome: netTaxableIncome,
      taxPayable: taxPayable,
      pieDataMap: pieData,
    );

    _isLoading = false;
    notifyListeners();
  }

  // Helper function from HomePage, now centralized
  double _flexibleGetDouble(SharedPreferences prefs, String key) {
    try {
      return prefs.getDouble(key) ?? 0.0;
    } catch (e) {
      try {
        return (prefs.getInt(key) ?? 0).toDouble();
      } catch (e2) {
         final valueString = prefs.getString(key);
         if (valueString == null || valueString.isEmpty) return 0.0;
         return double.tryParse(valueString.replaceAll(',', '')) ?? 0.0;
      }
    }
  }
} 