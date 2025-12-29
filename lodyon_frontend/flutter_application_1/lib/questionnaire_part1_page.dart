import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'questionnaire_part2_page.dart'; // Navigate to part 2

class QuestionnairePart1Page extends StatefulWidget {
  final bool fromSettings;

  const QuestionnairePart1Page({super.key, this.fromSettings = false});

  @override
  State<QuestionnairePart1Page> createState() => _QuestionnairePart1PageState();
}

class _QuestionnairePart1PageState extends State<QuestionnairePart1Page> {
  // --- Formal Green Theme Colors ---
  final Color primaryColor = const Color(0xFF356859); // deep green
  final Color secondaryColor = const Color(0xFFF5F5F5); // off-white
  final Color backgroundColor = const Color(0xFFFFFFFF); // white
  final Color textColor = const Color(0xFF222222); // dark gray

  List<String?> answers = List.generate(10, (_) => null);
  bool isLoading = true;

  // --- Questions for Part 1 ---
  final List<String> questions = [
    '1. Have you ever used tax deduction rights in government stimulus programs (e.g., Easy E-Receipt)?',
    '2. Have you ever purchased books/OTOP products for tax deduction?',
    '3. Have you ever traveled domestically to use tax deduction rights?',
    '4. Have you ever donated to hospitals/educational institutions for tax deduction?',
    '5. Have you ever invested in Retirement Mutual Fund (RMF) or Super Savings Fund (SSF)?',
    '6. Are you currently paying off a loan for purchasing/building your main residence?',
    '7. Do you have life and/or health insurance premiums paid regularly?',
    '8. Do you have children to take care of (under 25 years old and not yet of legal age)?',
    '9. Do you have parents aged 60+ under your care, and do they have income not exceeding 30,000 THB per year?',
    '10. Did your spouse have income in the last tax year?',
  ];

  final List<List<String>> options = [
    ['Yes', 'No'],
    ['Yes', 'No'],
    ['Yes', 'No'],
    ['Yes', 'No'],
    ['Yes', 'No'],
    ['Yes', 'No'],
    ['Yes', 'No'],
    ['Yes', 'No'],
    ['Yes', 'No'],
    ['Has income', 'No income'],
  ];

  @override
  void initState() {
    super.initState();
    _loadAnswers();
  }

  Future<void> _loadAnswers() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String?> savedAnswers = [];
    for (int i = 0; i < questions.length; i++) {
      savedAnswers.add(prefs.getString('question_$i'));
    }
    setState(() {
      answers = savedAnswers;
      isLoading = false;
    });
  }

  void _onNextPressed() {
    // Check if all questions are answered
    for (int i = 0; i < questions.length; i++) {
      if (answers[i] == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('กรุณาตอบคำถามให้ครบทุกข้อ', style: GoogleFonts.sarabun()),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }
    }

    // Pass answers to the next page
    final Map<String, String> part1Answers = {};
    for (int i = 0; i < answers.length; i++) {
      part1Answers['question_$i'] = answers[i]!;
    }

    Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => QuestionnairePart2Page(
        part1Answers: part1Answers,
        fromSettings: widget.fromSettings,
      ),
    ));
  }

  Widget _buildQuestion(int index) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          questions[index],
          style: GoogleFonts.sarabun(fontSize: 17, fontWeight: FontWeight.w600, color: textColor),
        ),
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
          'Questionnaire (Part 1/2)',
          style: GoogleFonts.sarabun(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        automaticallyImplyLeading: false,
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
          onPressed: _onNextPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
          child: Text(
            'Next',
            style: GoogleFonts.sarabun(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
