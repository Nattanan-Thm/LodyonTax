import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart'; // สำหรับบันทึก/โหลดค่า
// import 'personalinfo.dart'; // **Removed: สำหรับลิงก์ไปหน้าแก้ไขข้อมูลส่วนตัว**
import 'questionnaire_part1_page.dart'; // Import the new questionnaire page

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKeyPassword =
      GlobalKey<FormState>(); // Key สำหรับฟอร์มเปลี่ยนรหัสผ่าน

  // Controllers สำหรับเปลี่ยนรหัสผ่าน
  final _oldPassController = TextEditingController();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();

  // ตัวแปรสำหรับสถานะการแจ้งเตือนและความเป็นส่วนตัว
  bool _notificationsEnabled = true;
  String _notificationFrequency = 'Daily'; // Default value in English
  bool _privacyOption1 = true; // แชร์ข้อมูลกับเพื่อน
  bool _privacyOption2 = false; // แสดงสถานะออนไลน์

  final double sectionSpacing = 30; // ระยะห่างระหว่างส่วนต่างๆ
  final Color primaryColor = const Color(0xFF356859); // deep green
  final Color secondaryColor = const Color(0xFFF5F5F5); // off-white
  final Color backgroundColor = const Color(0xFFFFFFFF); // white
  final Color textColor = const Color(0xFF222222); // dark gray

  @override
  void initState() {
    super.initState();
    _loadSettings(); // โหลดการตั้งค่าเมื่อ Widget ถูกสร้าง
  }

  Future<void> _loadSettings() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
      _notificationFrequency =
          prefs.getString('notificationFrequency') ?? 'Daily';
      _privacyOption1 = prefs.getBool('privacyOption1') ?? true;
      _privacyOption2 = prefs.getBool('privacyOption2') ?? false;
    });
  }

  Future<void> _saveSettings() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', _notificationsEnabled);
    await prefs.setString('notificationFrequency', _notificationFrequency);
    await prefs.setBool('privacyOption1', _privacyOption1);
    await prefs.setBool('privacyOption2', _privacyOption2);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'บันทึกการตั้งค่าเรียบร้อยแล้ว',
          style: GoogleFonts.sarabun(),
        ),
      ),
    );
  }

  void _changePassword() {
    if (_formKeyPassword.currentState!.validate()) {
      if (_newPassController.text != _confirmPassController.text) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'รหัสผ่านใหม่ไม่ตรงกัน',
              style: GoogleFonts.sarabun(),
            ),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'เปลี่ยนรหัสผ่านเรียบร้อยแล้ว',
            style: GoogleFonts.sarabun(),
          ),
        ),
      );
      _oldPassController.clear();
      _newPassController.clear();
      _confirmPassController.clear();
      // TODO: ใส่ logic เปลี่ยนรหัสผ่านจริงที่นี่ (เช่น เรียก API)
    }
  }

  @override
  void dispose() {
    _oldPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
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
          'Settings',
          style: GoogleFonts.sarabun(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
          'Questionnaire',
          style: GoogleFonts.sarabun(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
                  const SizedBox(height: 10),
                  _buildSettingButton(
                    context: context,
        title: 'Edit Questionnaire',
                    icon: Icons.assignment,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const QuestionnairePart1Page(fromSettings: true),
                        ),
                      );
                    },
                  ),

                  SizedBox(height: sectionSpacing),

                  Text('เปลี่ยนรหัสผ่าน', style: GoogleFonts.sarabun(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: textColor,
        )),
                  const SizedBox(height: 10),
                  Form(
                    key: _formKeyPassword,
                    child: Column(
                      children: [
                        _buildPasswordField(
                          controller: _oldPassController,
                          labelText: 'Old Password',
                        ),
                        const SizedBox(height: 10),
                        _buildPasswordField(
                          controller: _newPassController,
                          labelText: 'New Password',
                          minLength: 6,
                        ),
                        const SizedBox(height: 10),
                        _buildPasswordField(
                          controller: _confirmPassController,
                          labelText: 'Confirm New Password',
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton(
                            onPressed: _changePassword,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Change Password',
                              style: GoogleFonts.sarabun(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: sectionSpacing),

                  Text('การแจ้งเตือน', style: GoogleFonts.sarabun(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: textColor,
        )),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    activeColor: primaryColor,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
          'Enable Notifications',
          style: GoogleFonts.sarabun(fontSize: 16, color: textColor),
        ),
                    value: _notificationsEnabled,
                    onChanged: (bool value) {
                      setState(() {
                        _notificationsEnabled = value;
                      });
                      _saveSettings();
                    },
                  ),
                  if (_notificationsEnabled)
                    Padding(
                      padding: const EdgeInsets.only(left: 16, top: 8),
                      child: DropdownButton<String>(
                        value: _notificationFrequency,
                        items:
                            <String>[
                              'Daily',
                              'Weekly',
                              'Monthly',
                            ].map<DropdownMenuItem<String>>((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(
                                  value,
                                  style: GoogleFonts.sarabun(color: textColor),
                                ),
                              );
                            }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            if (newValue != null)
                              _notificationFrequency = newValue;
                          });
                          _saveSettings();
                        },
                        style: GoogleFonts.sarabun(
                          fontSize: 16,
                          color: textColor,
                        ),
                      ),
                    ),

                  SizedBox(height: sectionSpacing),

                  Text('ความเป็นส่วนตัว', style: GoogleFonts.sarabun(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: textColor,
        )),
                  const SizedBox(height: 10),
                  CheckboxListTile(
                    activeColor: primaryColor,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
          'Share data with friends',
          style: GoogleFonts.sarabun(fontSize: 16, color: textColor),
        ),
                    value: _privacyOption1,
                    onChanged: (bool? value) {
                      setState(() {
                        if (value != null) _privacyOption1 = value;
                      });
                      _saveSettings();
                    },
                  ),
                  CheckboxListTile(
                    activeColor: primaryColor,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
          'Show online status',
          style: GoogleFonts.sarabun(fontSize: 16, color: textColor),
        ),
                    value: _privacyOption2,
                    onChanged: (bool? value) {
                      setState(() {
                        if (value != null) _privacyOption2 = value;
                      });
                      _saveSettings();
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingButton({
    required BuildContext context,
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: secondaryColor,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(icon, color: primaryColor, size: 28),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.sarabun(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: primaryColor.withOpacity(0.5), size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String labelText,
    int minLength = 0,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: labelText,
        filled: true,
        fillColor: secondaryColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryColor.withOpacity(0.2), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        labelStyle: GoogleFonts.sarabun(color: textColor.withOpacity(0.7)),
      ),
      obscureText: true,
      style: GoogleFonts.sarabun(fontSize: 16, color: textColor),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'กรุณากรอก$labelText';
        }
        if (minLength > 0 && value.length < minLength) {
          return '$labelText ต้องมีอย่างน้อย $minLength ตัวอักษร';
        }
        return null;
      },
    );
  }
}
