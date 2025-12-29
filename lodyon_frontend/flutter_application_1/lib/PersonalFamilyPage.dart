import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

// Data model to hold all the details for this deduction category
class PersonalFamilyDeductionDetails {
  String spouseStatus; // 'none', 'no_income'
  List<ChildInfo> childList;
  bool hasPregnancyExpenses;
  bool hasElderFather;
  bool hasElderMother;
  int disabledSupportCount;

  PersonalFamilyDeductionDetails({
    this.spouseStatus = 'none',
    List<ChildInfo>? childList,
    this.hasPregnancyExpenses = false,
    this.hasElderFather = false,
    this.hasElderMother = false,
    this.disabledSupportCount = 0,
  }) : childList = childList ?? [];

  // Calculate the total deduction from the details
  double get totalDeduction {
    double total = 60000; // Personal deduction

    if (spouseStatus == 'no_income') total += 60000;

    int bioChildBefore2561Count = 0;
    int bioChildFrom2561Count = 0;
    
    for (var child in childList) {
      if (!child.isAdopted) {
        if (child.year >= 2561) {
          bioChildFrom2561Count++;
        } else {
          bioChildBefore2561Count++;
        }
      }
    }
    
    // Total biological children deduction
    total += (bioChildFrom2561Count * 60000) + (bioChildBefore2561Count * 30000);

    // Adopted children deduction, capped at 3 and considering total children
    int totalBioChildren = bioChildFrom2561Count + bioChildBefore2561Count;
    int adoptedChildrenCount = childList.where((c) => c.isAdopted).length;
    int applicableAdoptedCount = (totalBioChildren + adoptedChildrenCount > 3) 
        ? (3 - totalBioChildren).clamp(0, 3) 
        : adoptedChildrenCount;

    total += applicableAdoptedCount * 60000;


    if (hasPregnancyExpenses) total += 60000;
    if (hasElderFather) total += 30000;
    if (hasElderMother) total += 30000;
    total += disabledSupportCount * 60000;

    return total;
  }
}

class ChildInfo {
  int year;
  bool isAdopted;
  ChildInfo({required this.year, required this.isAdopted});
}


class PersonalFamilyDeductionPage extends StatefulWidget {
  final PersonalFamilyDeductionDetails? initialDetails;

  const PersonalFamilyDeductionPage({
    Key? key,
    this.initialDetails,
  }) : super(key: key);

  @override
  _PersonalFamilyDeductionPageState createState() =>
      _PersonalFamilyDeductionPageState();
}

class _PersonalFamilyDeductionPageState
    extends State<PersonalFamilyDeductionPage> {
  
  late PersonalFamilyDeductionDetails _details;
  late TextEditingController _disabledCountController;

  @override
  void initState() {
    super.initState();
    // Initialize with provided details or create new ones
    _details = widget.initialDetails ?? PersonalFamilyDeductionDetails();
    
    // Setup controller with initial value
    _disabledCountController = TextEditingController(
      text: _details.disabledSupportCount > 0 
        ? _details.disabledSupportCount.toString() 
        : ''
    );
  }
  
  @override
  void dispose() {
    _disabledCountController.dispose();
    super.dispose();
  }

  // --- UI Building Widgets ---

  Widget _buildItemRow({
    required Widget child,
    EdgeInsets? padding = const EdgeInsets.symmetric(vertical: 6.0),
  }) {
    return Padding(
      padding: padding!,
      child: child,
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24.0, bottom: 8.0),
      child: Text(
        title,
        style: GoogleFonts.sarabun(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF356859),
        ),
      ),
    );
  }

  Widget spouseRadio(String value, String label, String deductionInfo) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _details.spouseStatus = value;
        });
      },
      child: _buildItemRow(
        child: Row(
          children: [
            Radio<String>(
              value: value,
              groupValue: _details.spouseStatus,
              onChanged: (val) {
                setState(() {
                  _details.spouseStatus = val!;
                });
              },
              activeColor: const Color(0xFF356859),
            ),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.sarabun(fontSize: 16),
              ),
            ),
            if (deductionInfo.isNotEmpty)
              Text(
                deductionInfo,
                style: GoogleFonts.sarabun(fontSize: 16, color: Colors.black54),
              ),
          ],
        ),
      ),
    );
  }

  void showAddChildDialog() {
    final yearController = TextEditingController();
    bool isAdopted = false;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('เพิ่มบุตร', style: GoogleFonts.sarabun()),
          content: StatefulBuilder(
            builder: (context, setStateDialog) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: yearController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'ปี พ.ศ. เกิด',
                      labelStyle: GoogleFonts.sarabun(),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Checkbox(
                        value: isAdopted,
                        onChanged: (val) {
                          setStateDialog(() {
                            isAdopted = val ?? false;
                          });
                        },
                      ),
                      Text('บุตรบุญธรรม', style: GoogleFonts.sarabun(fontSize: 16)),
                    ],
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              child: Text('ยกเลิก', style: GoogleFonts.sarabun()),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              child: Text('เพิ่ม', style: GoogleFonts.sarabun()),
              onPressed: () {
                int? year = int.tryParse(yearController.text);
                if (year == null || year < 2400 || year > 3000) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('กรุณากรอกปี พ.ศ. ให้ถูกต้อง', style: GoogleFonts.sarabun()),
                    backgroundColor: Colors.red,
                  ));
                  return;
                }
                setState(() {
                  _details.childList.add(ChildInfo(year: year, isAdopted: isAdopted));
                });
                Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );
  }

  void _onSaveAndExit() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('personal_family_self', '60000');
    await prefs.setString('personal_family_spouse', (_details.spouseStatus == 'no_income') ? '60000' : '0');
    
    double childDeduction = 0;
    int bioChildBefore2561 = 0;
    int bioChildFrom2561 = 0;
    int adopted = 0;
    for (var child in _details.childList) {
      if (!child.isAdopted) {
        if (child.year >= 2561) {
          bioChildFrom2561++;
        } else {
          bioChildBefore2561++;
        }
      } else {
        adopted++;
      }
    }
    
    int totalBioChildren = bioChildFrom2561 + bioChildBefore2561;
    int applicableAdoptedCount = (totalBioChildren + adopted > 3) 
        ? (3 - totalBioChildren).clamp(0, 3) 
        : adopted;
    childDeduction = (bioChildFrom2561 * 60000) + (bioChildBefore2561 * 30000) + (applicableAdoptedCount * 60000);

    await prefs.setString('personal_family_child', childDeduction.toString());
    await prefs.setString('personal_family_parent', ((_details.hasElderFather ? 30000 : 0) + (_details.hasElderMother ? 30000 : 0)).toString());
    await prefs.setString('personal_family_pregnancy', (_details.hasPregnancyExpenses ? 60000 : 0).toString());
    await prefs.setString('personal_family_disabled', (_details.disabledSupportCount * 60000).toString());
    
    Navigator.pop(context, _details);
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final appBarHeight = screenHeight * 0.1;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(appBarHeight),
        child: AppBar(
          backgroundColor: const Color(0xFF356859),
          elevation: 0,
          automaticallyImplyLeading: false, 
          title: Row(
            children: [
              const Icon(Icons.house, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Text(
                'Personal and Family Deductions',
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader("1. Personal Deduction"),
                  _buildItemRow(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("For Taxpayer", style: GoogleFonts.sarabun(fontSize: 16)),
                        Text("60,000 THB", style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  
                  const Divider(height: 1),

                  _buildSectionHeader("2. Spouse"),
                  spouseRadio('no_income', 'Spouse has no income', '60,000 THB'),
                  spouseRadio('has_income', 'Spouse has income', '-'),
                  spouseRadio('none', 'No spouse', '-'),

                  const Divider(height: 1),

                  _buildSectionHeader("3. Children"),
                  ..._details.childList.asMap().entries.map((entry) {
                    int index = entry.key;
                    ChildInfo child = entry.value;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 2, horizontal: 0),
                      title: Text(
                        "Child ${index + 1}: Born in ${child.year} ${child.isAdopted ? '(Adopted)' : ''}",
                        style: GoogleFonts.sarabun(fontSize: 16),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () => setState(() => _details.childList.removeAt(index)),
                      ),
                    );
                  }).toList(),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: showAddChildDialog,
                      icon: const Icon(Icons.add),
                      label: Text('Add Child', style: GoogleFonts.sarabun(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  Text(
                    "• Born before 2018: 30,000 THB\n• Born from 2018: 60,000 THB\n• Adopted child: 60,000 THB\n*Total not exceeding 3 children*",
                    style: GoogleFonts.sarabun(fontSize: 14, color: Colors.grey[700], height: 1.5),
                  ),
                  
                  const Divider(height: 24),

                  _buildSectionHeader("4. Pregnancy and Childbirth Expenses"),
                   _buildItemRow(
                    child: Row(
                      children: [
                         Expanded(
                           child: Column(
                             crossAxisAlignment: CrossAxisAlignment.start,
                             children: [
                               Text("Has pregnancy and childbirth expenses", style: GoogleFonts.sarabun(fontSize: 16)),
                               Text("Actual expenses up to 60,000 THB", style: GoogleFonts.sarabun(fontSize: 14, color: Colors.grey[700])),
                             ],
                           ),
                         ),
                        Checkbox(
                          value: _details.hasPregnancyExpenses,
                          onChanged: (val) => setState(() => _details.hasPregnancyExpenses = val ?? false),
                          activeColor: const Color(0xFF356859),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1),

                  _buildSectionHeader("5. Support for Parents (Age 60+)"),
                   _buildItemRow(
                     child: Row(
                       children: [
                         Expanded(child: Text("Support for Father (30,000 THB)", style: GoogleFonts.sarabun(fontSize: 16))),
                         Checkbox(
                           value: _details.hasElderFather,
                           onChanged: (val) => setState(() => _details.hasElderFather = val ?? false),
                           activeColor: const Color(0xFF356859),
                         ),
                       ],
                     ),
                   ),
                   _buildItemRow(
                     child: Row(
                       children: [
                         Expanded(child: Text("Support for Mother (30,000 THB)", style: GoogleFonts.sarabun(fontSize: 16))),
                         Checkbox(
                           value: _details.hasElderMother,
                           onChanged: (val) => setState(() => _details.hasElderMother = val ?? false),
                           activeColor: const Color(0xFF356859),
                         ),
                       ],
                     ),
                   ),

                  const Divider(height: 24),

                  _buildSectionHeader("6. Support for Disabled or Incapacitated"),
                  _buildItemRow(
                    padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
                    child: Row(
                      children: [
                        Expanded(child: Text("Number (60,000 THB per person)", style: GoogleFonts.sarabun(fontSize: 16))),
                        SizedBox(
                          width: 100,
                          child: TextField(
                            controller: _disabledCountController,
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              isDense: true,
                              hintText: '0',
                            ),
                            onChanged: (val) {
                              setState(() {
                                _details.disabledSupportCount = int.tryParse(val) ?? 0;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text("person(s)", style: GoogleFonts.sarabun(fontSize: 16)),
                      ],
                    ),
                  ),
                   Padding(
                     padding: const EdgeInsets.only(top: 8.0),
                     child: Text(
                      "Deduction 60,000 THB/person",
                      style: GoogleFonts.sarabun(fontSize: 14, color: Colors.grey[700]),
                                         ),
                   ),
                   const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 8,
                    offset: const Offset(0, -4),
                  )
                ]),
            padding: EdgeInsets.fromLTRB(32, 16, 32, MediaQuery.of(context).padding.bottom + 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Deduction:',
                      style: GoogleFonts.sarabun(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${NumberFormat("#,##0").format(_details.totalDeduction)} THB',
                      style: GoogleFonts.sarabun(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF356859),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      label: Text(
                        "Back",
                        style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black54,
                        elevation: 1,
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: Colors.grey[300]!)),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: _onSaveAndExit,
                      label: Text(
                        "Save",
                        style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF356859),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}