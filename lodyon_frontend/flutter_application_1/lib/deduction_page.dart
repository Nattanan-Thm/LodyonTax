import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'tax_data_manager.dart';
import 'user_profile_analyzer.dart';

import 'donation.dart';
import 'stimulus_page.dart';
import 'PersonalFamilyPage.dart';
import 'GuaranteePage.dart';

class DeductionPage extends StatefulWidget {
  final double totalIncome;
  final ValueChanged<double>? onSubmitNetIncome;

  const DeductionPage({
    Key? key,
    this.totalIncome = 0.0,
    this.onSubmitNetIncome,
  }) : super(key: key);

  @override
  State<DeductionPage> createState() => _DeductionPageState();
}

class _DeductionPageState extends State<DeductionPage> {
  PersonalFamilyDeductionDetails? _personalFamilyDetails;
  GuaranteeDetails? guaranteeDetails;
  DonationDetails? _donationDetails;
  double _donationDeduction = 0.0;
  StimulusDetails? _stimulusDetails;
  
  UserProfile? _userProfile;
  Map<String, String?> _userAnswers = {};
  List<SmartRecommendation> _recommendations = [];
  bool _isLoadingProfile = true;
  bool _isLoading = true;

  double get totalDeduction {
    return (_personalFamilyDetails?.totalDeduction ?? 0.0) +
        (guaranteeDetails?.totalDeduction ?? 0.0) +
        (_donationDetails?.totalDeduct ?? 0.0) +
        (_stimulusDetails?.totalDeduction ?? 0.0);
  }

  Future<void> _saveTotalDeduction() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('totalDeduction', totalDeduction);
    await prefs.setDouble('personalFamilyDeductionTotal', _personalFamilyDetails?.totalDeduction ?? 0.0);
    await prefs.setDouble('guaranteeDeductionTotal', guaranteeDetails?.totalDeduction ?? 0.0);
    await prefs.setDouble('donationDeductionTotal', _donationDetails?.totalDeduct ?? 0.0);
    await prefs.setDouble('stimulusDeductionTotal', _stimulusDetails?.totalDeduction ?? 0.0);
  }

  double get netIncome =>
      (widget.totalIncome - totalDeduction).clamp(0, double.infinity);

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() { _isLoadingProfile = true; });
    try {
      final prefs = await SharedPreferences.getInstance();
      final analyzer = UserProfileAnalyzer();
      const int questionCount = 19;
      final Map<String, String?> userAnswers = {};
      for (int i = 0; i < questionCount; i++) {
        userAnswers['question_$i'] = prefs.getString('question_$i');
      }
      // Manually add text field answers
      userAnswers['monthlySavings'] = prefs.getString('monthlySavings');
      userAnswers['emergencyFundMonths'] = prefs.getString('emergencyFundMonths');

      if (mounted) {
        setState(() {
          _userAnswers = userAnswers;
          _userProfile = analyzer.analyze(_userAnswers);
          _isLoadingProfile = false;
          _updateSmartRecommendations();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
          _userProfile = UserProfile.unknown;
          _recommendations = [];
        });
      }
    }
  }

  void _updateSmartRecommendations() {
    if (_userProfile == null || !_userAnswers.containsKey('monthlySavings')) return;

    final analyzer = UserProfileAnalyzer();
    final deductionData = DeductionData(
      personalFamily: _personalFamilyDetails?.totalDeduction ?? 0.0,
      guaranteeDetails: guaranteeDetails,
      donation: _donationDeduction,
      stimulus: _stimulusDetails?.totalDeduction ?? 0.0,
      totalIncome: widget.totalIncome,
      userTypeId: 1, // Placeholder, should be fetched from user data
    );

    final newRecommendations = analyzer.getFinalRecommendations(
      _userProfile!,
      _userAnswers,
      deductionData,
    );

    if (mounted) {
      setState(() {
        _recommendations = newRecommendations;
      });
    }
  }

  void _resetDeductions() async {
    // Remove SharedPreferences data for each category
    final prefs = await SharedPreferences.getInstance();
    // Donation
    await prefs.remove('donation_general');
    await prefs.remove('donation_edonation');
    await prefs.remove('donation_political');
    await prefs.remove('donation_general_checked');
    await prefs.remove('donation_edonation_checked');
    await prefs.remove('donation_political_checked');
    // Stimulus (example: add keys used in stimulus_page.dart if any)
    await prefs.remove('stimulus_easyEReceipt');
    await prefs.remove('stimulus_homeInterest');
    await prefs.remove('stimulus_newHomeConstruction');
    await prefs.remove('stimulus_floodHomeRepair');
    await prefs.remove('stimulus_floodCarRepair');
    // Guarantee (example: add keys used in GuaranteePage if any)
    await prefs.remove('guarantee_lifeInsurance');
    await prefs.remove('guarantee_healthInsurance');
    await prefs.remove('guarantee_parentHealthInsurance');
    await prefs.remove('guarantee_pensionInsurance');
    await prefs.remove('guarantee_socialSecurity');
    await prefs.remove('guarantee_pvd');
    await prefs.remove('guarantee_rmf');
    await prefs.remove('guarantee_ssf');
    await prefs.remove('guarantee_gorSov');
    await prefs.remove('guarantee_thaiESG');
    // PersonalFamily (example: add keys used in PersonalFamilyPage if any)
    await prefs.remove('personal_family_spouse');
    await prefs.remove('personal_family_child');
    await prefs.remove('personal_family_parent');
    await prefs.remove('personal_family_self');
    setState(() {
      _personalFamilyDetails = null;
      guaranteeDetails = null;
      _donationDetails = null;
      _donationDeduction = 0.0;
      _stimulusDetails = null;
      _recommendations = [];
      _saveTotalDeduction();
    });
  }

  String _formatCurrency(double amount) {
    return NumberFormat("#,##0.00").format(amount);
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final appBarHeight = screenHeight * 0.1;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: appBarHeight,
        automaticallyImplyLeading: false,
        backgroundColor: const Color(0xFF356859),
        elevation: 0,
        titleSpacing: 0,
        title: Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 20, bottom: 10),
            child: Text(
              'Tax Deduction',
              style: GoogleFonts.sarabun(
                fontSize: 23,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
      body: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: Text(
                  'Select and enter the deduction information you want',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.black,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildDeductionIcons(context),
              const SizedBox(height: 32),
              _buildSmartRecommendationsSection(),
              const SizedBox(height: 24),
              if (totalDeduction > 0) _buildDeductionPieChart(),
              const SizedBox(height: 12),
              Text(
                'Total Deduction Amount: ${_formatCurrency(totalDeduction)} Baht',
                style: GoogleFonts.sarabun(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF356859),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Net Taxable Income (Remaining for Tax Calculation): ${_formatCurrency(netIncome)} Baht',
                style: GoogleFonts.sarabun(
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 36),
              Center(
                child: Wrap(
                  spacing: 16,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF356859),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 32, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _onCalculatePressed,
                      child: const Text(
                        'Calculate Tax',
                        style: TextStyle(fontSize: 16, color: Colors.white),
                      ),
                    ),
                    if (totalDeduction > 0)
                      TextButton(
                        onPressed: _resetDeductions,
                        child: const Text(
                          'Reset Data',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.redAccent,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSmartRecommendationsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Smart Recommendations',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        _isLoadingProfile
            ? const Center(child: CircularProgressIndicator())
            : _recommendations.isNotEmpty
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _recommendations.map((recommendation) {
                      final recommendationTitle = recommendationTitles[recommendation.type] ?? "Recommendation";
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(fontSize: 14, color: Colors.black87, fontFamily: 'Sarabun'),
                            children: [
                              TextSpan(
                                text: '$recommendationTitle: ',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              TextSpan(text: recommendation.title),
                              if (recommendation.recommendedAmount != null && recommendation.recommendedAmount! > 0)
                                TextSpan(
                                  text: '\nRecommended: ${NumberFormat("#,##0").format(recommendation.recommendedAmount)} Baht',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              if (recommendation.taxSaving != null && recommendation.taxSaving! > 0)
                                TextSpan(
                                  text: ' (Tax Saving ~${NumberFormat("#,##0").format(recommendation.taxSaving)} Baht)',
                                  style: TextStyle(color: Colors.green.shade700, fontStyle: FontStyle.italic),
                                ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  )
                : const Text('No recommendations at this time', style: TextStyle(fontSize: 14)),
      ],
    );
  }

  Widget _buildDeductionPieChart() {
    final Map<String, double> deductionData = {
      'Personal/Family': _personalFamilyDetails?.totalDeduction ?? 0.0,
      'Insurance': guaranteeDetails?.totalDeduction ?? 0.0,
      'Donation': _donationDeduction,
      'Stimulus': _stimulusDetails?.totalDeduction ?? 0.0,
    };

    final List<Color> colorList = [
      const Color(0xFF356859), // Deep Green
      const Color(0xFFB9E4C9), // Light Green
      const Color(0xFFFD5523), // Orange
      const Color(0xFF6A7FDB), // Blue
      Colors.purple.shade300,
    ];

    final filteredData = Map.fromEntries(
        deductionData.entries.where((entry) => entry.value > 0));

    if (filteredData.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return Column(
      children: [
        const Text(
          'Deduction Proportion',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: _generatePieSections(filteredData, colorList),
            ),
          ),
        ),
        const SizedBox(height: 24),
        _buildLegend(filteredData, colorList),
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 12),
      ],
    );
  }

  List<PieChartSectionData> _generatePieSections(Map<String, double> data, List<Color> colors) {
    double totalValue = data.values.fold(0, (previousValue, element) => previousValue + element);
    if (totalValue == 0) return [];
    
    int i = 0;
    return data.entries.map((entry) {
      final percentage = (entry.value / totalValue) * 100;
      return PieChartSectionData(
        color: colors[i++ % colors.length],
        value: entry.value,
        title: '${percentage.toStringAsFixed(0)}%',
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  Widget _buildLegend(Map<String, double> data, List<Color> colors) {
    int i = 0;
    return Wrap(
      spacing: 24,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: data.entries.map((entry) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              color: colors[i++ % colors.length],
            ),
            const SizedBox(width: 8),
            Text(entry.key),
          ],
        );
      }).toList(),
    );
  }

  void _navigateToPage(Widget page) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => page),
    );

    if (result != null) {
      if (result is PersonalFamilyDeductionDetails) {
        setState(() => _personalFamilyDetails = result);
      } else if (result is GuaranteeDetails) {
        setState(() => guaranteeDetails = result);
      } else if (result is DonationDetails) {
        setState(() {
          _donationDetails = result;
          _donationDeduction = result.totalDeduct ?? 0.0;
        });
      } else if (result is StimulusDetails) {
        setState(() => _stimulusDetails = result);
      }

      // After any deduction has been updated, save the total and refresh the data manager.
      await _saveTotalDeduction();
      if (mounted) {
        Provider.of<TaxDataManager>(context, listen: false).loadData();
        _updateSmartRecommendations(); // Also update recommendations
      }
    }
  }

  Widget _buildDeductionIcons(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _buildIcon(
            Icons.family_restroom, 'Personal\nFamily',
            () => _navigateToPage(
              PersonalFamilyDeductionPage(initialDetails: _personalFamilyDetails),
            ),
          ),
          _buildIcon(
            Icons.health_and_safety, 'Insurance',
            () => _navigateToPage(
              GuaranteePage(
                initialDetails: guaranteeDetails,
                currentTotalIncome: widget.totalIncome,
              ),
            ),
          ),
          _buildIcon(
            Icons.card_giftcard, 'Donation',
             () => _navigateToPage(
               DonationPage(
                initialDetails: _donationDetails,
                incomeAfterExpenses: widget.totalIncome,
              ),
            ),
          ),
          _buildIcon(
            Icons.store, 'Government Project',
             () => _navigateToPage(
              StimulusPage(
                initialDetails: _stimulusDetails,
                incomeAfterExpenses: widget.totalIncome,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIcon(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 80,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: const BoxDecoration(
                color: Color(0xFF356859),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 6),
            Container(
              height: 32,
              alignment: Alignment.center,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onCalculatePressed() {
    // Save the final total before navigating
    _saveTotalDeduction();
    // Also trigger a reload for homepage
    Provider.of<TaxDataManager>(context, listen: false).loadData();

    // Use the callback to navigate to the calculation page
    widget.onSubmitNetIncome?.call(netIncome);
  }
}

class RecommendationCard extends StatelessWidget {
  final SmartRecommendation recommendation;

  const RecommendationCard({Key? key, required this.recommendation}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final title = recommendationTitles[recommendation.type] ?? "Recommendation";
    IconData icon;
    Color color;

    switch (recommendation.type) {
      case RecommendationType.opportunity:
        icon = Icons.lightbulb_outline;
        color = Colors.blue.shade700;
        break;
      case RecommendationType.goodPoint:
        icon = Icons.check_circle_outline;
        color = Colors.green.shade700;
        break;
      case RecommendationType.caution:
        icon = Icons.warning_amber_outlined;
        color = Colors.orange.shade800;
        break;
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withOpacity(0.5), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    recommendation.title,
                    style: const TextStyle(fontSize: 14, height: 1.4),
                  ),
                  if (recommendation.taxSaving != null && recommendation.taxSaving! > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Tax Saving ~${NumberFormat("#,##0").format(recommendation.taxSaving)} Baht',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade800,
                      ),
                    )
                  ]
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
