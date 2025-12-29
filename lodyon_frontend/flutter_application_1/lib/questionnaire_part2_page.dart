import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart'; // To navigate to home page

class QuestionnairePart2Page extends StatefulWidget {
  final Map<String, String> part1Answers;
  final bool fromSettings;

  const QuestionnairePart2Page({
    super.key,
    required this.part1Answers,
    this.fromSettings = false,
  });

  @override
  State<QuestionnairePart2Page> createState() => _QuestionnairePart2PageState();
}

class _QuestionnairePart2PageState extends State<QuestionnairePart2Page> {
  // --- Formal Green Theme Colors ---
  final Color primaryColor = const Color(0xFF356859); // deep green
  final Color secondaryColor = const Color(0xFFF5F5F5); // off-white
  final Color backgroundColor = const Color(0xFFFFFFFF); // white
  final Color textColor = const Color(0xFF222222); // dark gray

  // State for Part 2
  List<String?> answers = List.generate(9, (_) => null);
  final TextEditingController _monthlySavingsController = TextEditingController();
  final TextEditingController _emergencyFundMonthsController = TextEditingController();
  bool isLoading = true;

  // --- Questions for Part 2 (indices 10 to 18) ---
  final List<String> questions = [
    '11. What is your most important financial goal in the next 1-5 years?',
    '12. How much additional money can you save for investment per month (besides current savings)?',
    '13. What level of investment risk can you accept?',
    '14. Have you planned for retirement?',
    '15. Do you have a Provident Fund (PVD) or GPF (for government officers)?',
    '16. How many months of emergency fund do you have?',
    '17. Do you have any significant debt other than a mortgage?',
    '18. How much investment experience do you have?',
    '19. Do you expect your income to change significantly in the next 1-3 years?',
  ];

  final List<List<String>> options = [
    ['Buy house/condo', 'Save for children’s education', 'Retirement planning', 'Other'],
    [], // Text Field for question 12
    ['Low (focus on cash flow)', 'Medium (accept some volatility)', 'High (ready for risk for high returns)'],
    ['Already planned', 'Planning', 'Not yet planned'],
    ['Yes', 'No'],
    [], // Text Field for question 16
    ['Yes', 'No'],
    ['Never invested', 'Some experience (e.g. mutual funds)', 'Regular investor (diverse portfolio)'],
    ['Expect significant increase', 'Expect slight increase', 'No change', 'Expect decrease'],
  ];

  @override
  void initState() {
    super.initState();
    _loadAnswers();
  }

  @override
  void dispose() {
    _monthlySavingsController.dispose();
    _emergencyFundMonthsController.dispose();
    super.dispose();
  }

  Future<void> _loadAnswers() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String?> savedAnswers = [];
    for (int i = 0; i < questions.length; i++) {
      savedAnswers.add(prefs.getString('question_${i + 10}'));
    }
    _monthlySavingsController.text = prefs.getString('monthlySavings') ?? '';
    _emergencyFundMonthsController.text = prefs.getString('emergencyFundMonths') ?? '';
    setState(() {
      answers = savedAnswers;
      isLoading = false;
    });
  }

  Future<void> _saveAnswers() async {
    final prefs = await SharedPreferences.getInstance();
    final allAnswers = Map<String, String>.from(widget.part1Answers);

    // Add answers from part 2
    for (int i = 0; i < answers.length; i++) {
      if (answers[i] != null) {
        allAnswers['question_${i + 10}'] = answers[i]!;
      }
    }
    allAnswers['monthlySavings'] = _monthlySavingsController.text;
    allAnswers['emergencyFundMonths'] = _emergencyFundMonthsController.text;

    // Save all to SharedPreferences
    for (var entry in allAnswers.entries) {
      await prefs.setString(entry.key, entry.value);
    }
  }

  void _onSavePressed() async {
    for (int i = 0; i < questions.length; i++) {
      // Skip validation for text fields, they are checked separately
      if (options[i].isNotEmpty && answers[i] == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please answer all questions.', style: GoogleFonts.sarabun()), backgroundColor: Colors.redAccent),
        );
        return;
      }
    }
    if (_monthlySavingsController.text.isEmpty || _emergencyFundMonthsController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please fill in all number fields.', style: GoogleFonts.sarabun()), backgroundColor: Colors.redAccent),
      );
      return;
    }

    await _saveAnswers();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Data saved successfully!', style: GoogleFonts.sarabun()),
          backgroundColor: primaryColor,
        ),
      );

      if (widget.fromSettings) {
        // If coming from settings, pop back two pages to return to settings
        int count = 0;
        Navigator.of(context).popUntil((_) => count++ >= 2);
      } else {
        // If from new user registration, go to home page
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const MainNavigation(initialIndex: 2)),
          (route) => false,
        );
      }
    }
  }

  Widget _buildTextFieldInput({required TextEditingController controller, required String hintText}) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        hintText: hintText == '\u0e15\u0e31\u0e27\u0e40\u0e25\u0e02 (\u0e1a\u0e32\u0e17)' ? 'Amount (THB)' :
                 hintText == '\u0e15\u0e31\u0e27\u0e40\u0e25\u0e02 (\u0e40\u0e14\u0e37\u0e2d\u0e19)' ? 'Amount (months)' : hintText,
        filled: true,
        fillColor: secondaryColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: primaryColor, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        hintStyle: GoogleFonts.sarabun(color: textColor.withOpacity(0.7)),
      ),
      style: GoogleFonts.sarabun(fontSize: 16, color: textColor),
    );
  }

  Widget _buildQuestion(int index) {
    // Question 12 -> index 1
    if (index == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(questions[index], style: GoogleFonts.sarabun(fontSize: 17, fontWeight: FontWeight.w600, color: textColor)),
          const SizedBox(height: 8),
          _buildTextFieldInput(controller: _monthlySavingsController, hintText: '\u0e15\u0e31\u0e27\u0e40\u0e25\u0e02 (\u0e1a\u0e32\u0e17)'),
          const SizedBox(height: 24),
        ],
      );
    }
    // Question 16 -> index 5
    if (index == 5) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(questions[index], style: GoogleFonts.sarabun(fontSize: 17, fontWeight: FontWeight.w600, color: textColor)),
          const SizedBox(height: 8),
          _buildTextFieldInput(controller: _emergencyFundMonthsController, hintText: '\u0e15\u0e31\u0e27\u0e40\u0e25\u0e02 (\u0e40\u0e14\u0e37\u0e2d\u0e19)'),
          const SizedBox(height: 24),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(questions[index], style: GoogleFonts.sarabun(fontSize: 17, fontWeight: FontWeight.w600, color: textColor)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10.0,
          runSpacing: 10.0,
          children: options[index].map((option) {
            final isSelected = answers[index] == option;
            return ChoiceChip(
              label: Text(
                option,
                style: GoogleFonts.sarabun(
                  fontSize: 15,
                  color: isSelected ? Colors.white : textColor,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() => answers[index] = option);
                }
              },
              selectedColor: primaryColor,
              backgroundColor: secondaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide.none,
              ),
              showCheckmark: false,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        toolbarHeight: screenHeight * 0.1,
        title: Text(
          'Questionnaire (Part 2/2)',
          style: GoogleFonts.sarabun(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32.0),
                    child: Container(
                      margin: const EdgeInsets.only(top: 10),
                      decoration: BoxDecoration(
                        color: secondaryColor,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 2,
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          )
                        ],
                      ),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(20.0),
                        itemCount: questions.length,
                        itemBuilder: (context, index) => _buildQuestion(index),
                      ),
                    ),
                  ),
                ),
                _buildBottomButton(),
              ],
            ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      color: backgroundColor,
      child: SafeArea(
        child: ElevatedButton(
          onPressed: _onSavePressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
          child: Text(
            'Save',
            style: GoogleFonts.sarabun(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
      ),
    );
  }
} 