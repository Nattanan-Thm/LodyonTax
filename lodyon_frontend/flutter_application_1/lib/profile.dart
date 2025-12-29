import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'welcome.dart'; // เพิ่มหรือแก้ไขบรรทัดนี้ (ใช้ตัวเล็กทั้งหมด)

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // Original variables for displaying data
  String _fullName = '';
  String _age = '';
  String _phone = '';
  String _email = '';
  String _occupation = '';
  String _maritalStatus = '';
  String _numberOfChildren = '';
  String _profileImage = '';
  String _userId = ''; // เพิ่มตัวแปร userId

  // Controllers for editing text fields
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController
  _ageController; // For display, calculated from birthdate
  late TextEditingController _occupationController;
  late TextEditingController _numberOfChildrenController;

  // Track if we are in editing mode
  bool _isEditing = false;

  final Color primaryColor = const Color(0xFF356859); // deep green
  final Color secondaryColor = const Color(0xFFF5F5F5); // off-white
  final Color backgroundColor = const Color(0xFFFFFFFF); // white
  final Color textColor = const Color(0xFF222222); // dark gray

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _ageController = TextEditingController();
    _occupationController = TextEditingController();
    _numberOfChildrenController = TextEditingController();
    _loadProfileData(); // โหลดข้อมูลเมื่อ Widget ถูกสร้าง
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _ageController.dispose();
    _occupationController.dispose();
    _numberOfChildrenController.dispose();
    super.dispose();
  }

  // ฟังก์ชันสำหรับโหลดข้อมูลโปรไฟล์จาก API
  Future<void> _loadProfileData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');
      token ??= prefs.getString('access_token');
      token ??= prefs.getString('jwt');

      if (token == null || token.isEmpty) {
        setState(() {
          _fullName = 'ยังไม่ได้เข้าสู่ระบบ';
          _email = '';
          _age = '';
          _maritalStatus = '';
          _profileImage = '';
          _phone = '';
          _occupation = '';
          _numberOfChildren = '';
          _nameController.text = _fullName;
          _emailController.text = _email;
          _phoneController.text = _phone;
          _ageController.text = _age;
          _occupationController.text = _occupation;
          _numberOfChildrenController.text = _numberOfChildren;
        });
        return;
      }
      final response = await http.get(
        Uri.parse('http://localhost:8000/me'),
        headers: {'Authorization': 'Bearer ' + token},
      );
      print('DEBUG: /me response.body = ${response.body}'); // เพิ่ม log ตรงนี้
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // print('DEBUG: /me data = $data'); // เพิ่ม log ถ้าต้องการ
        setState(() {
          _userId = data['id']?.toString() ?? ''; // ใช้ id เท่านั้น
          print('DEBUG: _userId set to $_userId');
          _fullName = data['name'] ?? 'ยังไม่ได้ระบุ';
          _email = data['email'] ?? 'ยังไม่ได้ระบุ';

          // คำนวณอายุจาก birthdate
          if (data['birthdate'] != null &&
              data['birthdate'].toString().length >= 10) {
            try {
              final birthDate = DateTime.parse(data['birthdate'].toString());
              final now = DateTime.now();
              int age = now.year - birthDate.year;
              if (now.month < birthDate.month ||
                  (now.month == birthDate.month && now.day < birthDate.day)) {
                age--;
              }
              _age = age.toString();
            } catch (e) {
              _age = 'ยังไม่ได้ระบุ';
            }
          } else {
            _age = 'ยังไม่ได้ระบุ';
          }
          // แปลง status เป็นภาษาไทย
          final status = data['status'] ?? '';
          switch (status) {
            case 'SINGLE':
              _maritalStatus = 'โสด';
              break;
            case 'MARRIED':
              // แก้ไข: ให้แมป 'MARRIED' ไปยัง 'สมรส' ซึ่งเป็นตัวเลือกทั่วไปใน Dropdown
              _maritalStatus = 'สมรส';
              break;
            case 'DIVORCED':
              _maritalStatus = 'หย่าร้าง';
              break;
            default:
              _maritalStatus = 'ยังไม่ได้ระบุ';
          }
          if (data['image'] != null && data['image'].toString().isNotEmpty) {
            _profileImage = 'http://localhost:8000/' + data['image'].toString();
          } else {
            _profileImage = '';
          }
          _phone = data['phone'] ?? 'ยังไม่ได้ระบุ';

          // อาชีพดึงจาก type_id
          if (data['type_id'] == null) {
            _occupation = 'ยังไม่ได้ระบุ';
          } else if (data['type_id'] == 1) {
            _occupation = 'พนักงานประจำ';
          } else if (data['type_id'] == 2) {
            _occupation = 'ฟรีแลนซ์';
          } else {
            _occupation = 'ประเภทที่ ${data['type_id']}';
          }

          // นับจำนวนบุตรจาก children ถ้ามี
          if (data['children'] != null && data['children'] is List) {
            final childrenList = data['children'] as List;
            // ถ้ามี children แม้ 0 คน ให้แสดงเป็น "0" หรือจำนวนจริง
            _numberOfChildren = (childrenList.length).toString();
          } else if (data['num_children'] != null) {
            _numberOfChildren = data['num_children'].toString();
          } else {
            _numberOfChildren = '0'; // เปลี่ยนจาก 'ยังไม่ได้ระบุ' เป็น '0'
          }

          // Update controllers with loaded data
          _nameController.text = _fullName;
          _emailController.text = _email;
          _phoneController.text = _phone;
          _ageController.text =
              _age; // This is a display value, not directly editable
          _occupationController.text = _occupation;
          _numberOfChildrenController.text = _numberOfChildren;
        });

        // Save essential profile data to SharedPreferences for other pages to use
        await prefs.setString('fullName', _fullName);
        await prefs.setString('age', _age);
        await prefs.setString('maritalStatus', _maritalStatus); // Save as Thai string
        await prefs.setString('occupation', _occupation);
        await prefs.setString('numberOfChildren', _numberOfChildren);

      } else if (response.statusCode == 401) {
        setState(() {
          _fullName = 'ยังไม่ได้เข้าสู่ระบบ';
          _email = '';
          _age = '';
          _maritalStatus = '';
          _profileImage = '';
          _phone = '';
          _occupation = '';
          _numberOfChildren = '';
          _nameController.text = _fullName;
          _emailController.text = _email;
          _phoneController.text = _phone;
          _ageController.text = _age;
          _occupationController.text = _occupation;
          _numberOfChildrenController.text = _numberOfChildren;
        });
      } else {
        setState(() {
          _fullName = 'โหลดข้อมูลไม่สำเร็จ';
          _age = '';
          _phone = '';
          _email = '';
          _occupation = '';
          _maritalStatus = '';
          _numberOfChildren = '';
          _profileImage = '';
          _nameController.text = _fullName;
          _emailController.text = _email;
          _phoneController.text = _phone;
          _ageController.text = _age;
          _occupationController.text = _occupation;
          _numberOfChildrenController.text = _numberOfChildren;
        });
      }
    } catch (e) {
      setState(() {
        _fullName = 'เกิดข้อผิดพลาด';
        _age = '';
        _phone = '';
        _email = '';
        _occupation = '';
        _maritalStatus = '';
        _numberOfChildren = '';
        _profileImage = '';
        _nameController.text = _fullName;
        _emailController.text = _email;
        _phoneController.text = _phone;
        _ageController.text = _age;
        _occupationController.text = _occupation;
        _numberOfChildrenController.text = _numberOfChildren;
      });
    }
  }

  // ฟังก์ชันสำหรับบันทึกข้อมูลโปรไฟล์ที่แก้ไขแล้ว
  Future<void> _saveProfileData() async {
    // Basic validation
    if (_nameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _phoneController.text.isEmpty ||
        _occupationController.text.isEmpty ||
        _maritalStatus.isEmpty || // Marital status is selected from dropdown
        _numberOfChildrenController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('โปรดกรอกข้อมูลให้ครบถ้วน'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');
      token ??= prefs.getString('access_token');
      token ??= prefs.getString('jwt');

      if (token == null || token.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('คุณยังไม่ได้เข้าสู่ระบบ ไม่สามารถบันทึกข้อมูลได้'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Map Thai marital status to English for API
      String apiMaritalStatus = '';
      switch (_maritalStatus) {
        case 'โสด':
          apiMaritalStatus = 'SINGLE';
          break;
        case 'สมรส': // กรณีเลือก 'สมรส' ทั่วไป
        case 'สมรส (ไม่มีรายได้)':
        case 'สมรส (มีรายได้)':
          apiMaritalStatus = 'MARRIED';
          break;
        case 'หย่าร้าง':
          apiMaritalStatus = 'DIVORCED';
          break;
        default: // กรณีค่า 'ยังไม่ได้ระบุ' หรืออื่นๆที่ไม่คาดคิด
          apiMaritalStatus = ''; // หรือค่า default ที่ API รับได้
          break;
      }

      // เตรียมเฉพาะ field ที่มีการแก้ไขหรือไม่ว่าง
      Map<String, dynamic> updateData = {};
      if (_nameController.text.isNotEmpty)
        updateData['name'] = _nameController.text;
      if (_emailController.text.isNotEmpty)
        updateData['email'] = _emailController.text;
      if (_phoneController.text.isNotEmpty)
        updateData['phone'] = _phoneController.text;
      if (_occupationController.text.isNotEmpty)
        updateData['occupation'] = _occupationController.text;
      if (apiMaritalStatus.isNotEmpty) updateData['status'] = apiMaritalStatus;
      if (_numberOfChildrenController.text.isNotEmpty &&
          int.tryParse(_numberOfChildrenController.text) != null) {
        updateData['num_children'] = int.parse(
          _numberOfChildrenController.text,
        );
      }

      final response = await http.patch(
        Uri.parse('http://localhost:8000/users/$_userId'),
        headers: {
          'Authorization': 'Bearer ' + token,
          'Content-Type': 'application/json',
        },
        body: json.encode(updateData),
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('บันทึกข้อมูลสำเร็จ', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
            backgroundColor: primaryColor,
          ),
        );
        setState(() {
          _isEditing = false; // Exit editing mode
          _loadProfileData(); // Reload data to ensure display is updated
        });
      } else {
        final errorData = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'บันทึกข้อมูลไม่สำเร็จ: ${errorData['detail'] ?? response.statusCode}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เกิดข้อผิดพลาดในการบันทึกข้อมูล: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // List สถานภาพสมรสที่ใช้ในการแสดงผลและแก้ไข
  List<String> maritalStatusesOptions = [
    'โสด',
    'สมรส', // เพิ่มตัวเลือก 'สมรส' ทั่วไป
    'สมรส (ไม่มีรายได้)',
    'สมรส (มีรายได้)',
    'หย่าร้าง',
  ];

  void _changeProfilePicture(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('กดเปลี่ยนรูปโปรไฟล์ (ยังไม่เปิดใช้งาน)'),
      ), // แจ้งว่าเป็นฟังก์ชันที่ยังไม่พร้อม
    );
  }

  void _logoutConfirmation() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (_) => AlertDialog(
            title: Text(
              'ยืนยันการออกจากระบบ',
              style: GoogleFonts.sarabun(fontWeight: FontWeight.bold),
            ),
            content: Text(
              'คุณต้องการออกจากระบบหรือไม่?',
              style: GoogleFonts.sarabun(),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context, rootNavigator: true).pop();
                },
                child: Text(
                  'ยกเลิก',
                  style: GoogleFonts.sarabun(
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                onPressed: () async {
                  Navigator.of(context, rootNavigator: true).pop();
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.clear();
                  if (mounted) {
                    Navigator.of(
                      context,
                      rootNavigator: true,
                    ).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) => Welcome()),
                      (route) => false,
                    );
                  }
                },
                child: Text(
                  'ออกจากระบบ',
                  style: GoogleFonts.sarabun(
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
            ],
          ),
    );
  }

  void _goToSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SettingsPage()),
    );
  }

  // Widget ช่วยแสดงรายละเอียดโปรไฟล์ (ปรับให้รองรับการแก้ไข)
  Widget _buildProfileDetail({
    required String title,
    required String value,
    TextEditingController? controller,
    bool isEditable = false,
    TextInputType keyboardType = TextInputType.text,
    List<String>? dropdownOptions,
    void Function(String?)? onDropdownChanged,
  }) {
    // เพิ่มการตรวจสอบว่าค่า value ที่ส่งมามีอยู่ใน dropdownOptions หรือไม่
    String? effectiveValue = null;
    if (dropdownOptions != null && dropdownOptions.contains(value)) {
      effectiveValue = value;
    } else if (value == 'ยังไม่ได้ระบุ') {
      effectiveValue = null; // ถ้าเป็น 'ยังไม่ได้ระบุ' ให้ค่าเป็น null
    }
    // ถ้าไม่ใช่ 'ยังไม่ได้ระบุ' และไม่อยู่ใน options, effectiveValue จะยังคงเป็น null
    // ทำให้ DropdownButtonFormField แสดงเป็น hint แทนการ crash

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.sarabun(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          isEditable
              ? dropdownOptions != null
                  ? DropdownButtonFormField<String>(
                    value: effectiveValue, // ใช้ effectiveValue ที่ตรวจสอบแล้ว
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: primaryColor, width: 1.0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: primaryColor, width: 2.0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    style: GoogleFonts.sarabun(
                      fontSize: 18,
                      color: Colors.black54,
                    ),
                    items:
                        dropdownOptions.map((String option) {
                          return DropdownMenuItem<String>(
                            value: option,
                            child: Text(option, style: GoogleFonts.sarabun()),
                          );
                        }).toList(),
                    onChanged: onDropdownChanged,
                  )
                  : TextFormField(
                    controller: controller,
                    keyboardType: keyboardType,
                    readOnly:
                        title == 'อายุ'
                            ? true
                            : false, // Make Age field read-only
                    style: GoogleFonts.sarabun(
                      fontSize: 18,
                      color: Colors.black54,
                    ),
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: primaryColor, width: 1.0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: primaryColor, width: 2.0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  )
              : Text(
                value,
                style: GoogleFonts.sarabun(fontSize: 18, color: Colors.black54),
              ),
          const Divider(height: 24, thickness: 1, color: Colors.grey),
        ],
      ),
    );
  }

  void _deleteUser(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('token');
    if (token == null || _userId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ไม่พบ token หรือ user id', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)), backgroundColor: Colors.red),
        );
      }
      return;
    }
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('ยืนยันการลบ', style: GoogleFonts.sarabun(fontWeight: FontWeight.bold, color: textColor)),
        content: Text('คุณต้องการลบบัญชีนี้จริงหรือไม่? การลบจะไม่สามารถย้อนกลับได้', style: GoogleFonts.sarabun(color: textColor)),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: secondaryColor,
              foregroundColor: primaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(context),
            child: Text('ยกเลิก', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: primaryColor)),
          ),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.pop(context);
              try {
                final url = 'http://localhost:8000/users/$_userId';
                final response = await http.delete(
                  Uri.parse(url),
                  headers: {'Authorization': 'Bearer $token'},
                );
                if (response.statusCode == 200) {
                  await prefs.clear();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('ลบบัญชีผู้ใช้สำเร็จ', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)), backgroundColor: primaryColor),
                    );
                    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                  }
                } else {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('ลบผู้ใช้ไม่สำเร็จ: ${response.body}', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)), backgroundColor: Colors.red),
                    );
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('เกิดข้อผิดพลาดในการเชื่อมต่อ', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: Text('ลบ', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
          ),
        ],
      ),
    );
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
          'Profile',
          style: GoogleFonts.sarabun(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.check_circle_outline : Icons.edit, color: Colors.white, size: 28),
            onPressed: () {
              if (_isEditing) {
                _saveProfileData();
              } else {
                setState(() {
                  _isEditing = true;
                });
              }
            },
            tooltip: _isEditing ? 'Save Data' : 'Edit Data',
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white, size: 28),
            onPressed: () => _goToSettings(context),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: backgroundColor,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: secondaryColor,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.07),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Stack(
                            children: [
                              _profileImage.isNotEmpty
                                  ? ClipOval(
                                      child: Image.network(
                                        _profileImage,
                                        width: 110,
                                        height: 110,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) {
                                          return CircleAvatar(
                                            radius: 55,
                                            backgroundImage: AssetImage('assets/images/01.jpg'),
                                            backgroundColor: Colors.grey,
                                          );
                                        },
                                      ),
                                    )
                                  : CircleAvatar(
                                      radius: 55,
                                      backgroundImage: AssetImage('assets/images/01.jpg'),
                                      backgroundColor: Colors.grey,
                                    ),
                              if (!_isEditing)
                                Positioned(
                                  bottom: 0,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () => _changeProfilePicture(context),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: primaryColor, width: 2),
                                        color: primaryColor,
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt,
                                        size: 20,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _fullName,
                            style: GoogleFonts.sarabun(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                          ),
                          const SizedBox(height: 35),
                          // Editable profile details
                          _buildProfileDetail(
                            title: 'ชื่อ-นามสกุล',
                            value: _fullName,
                            controller: _nameController,
                            isEditable: _isEditing,
                          ),
                          _buildProfileDetail(
                            title: 'อีเมล',
                            value: _email,
                            controller: _emailController,
                            isEditable: _isEditing,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          _buildProfileDetail(
                            title: 'เบอร์โทรศัพท์',
                            value: _phone,
                            controller: _phoneController,
                            isEditable: _isEditing,
                            keyboardType: TextInputType.phone,
                          ),
                          _buildProfileDetail(
                            title: 'อายุ',
                            value: _age,
                            controller: _ageController,
                            isEditable: false,
                            keyboardType: TextInputType.number,
                          ),
                          _buildProfileDetail(
                            title: 'อาชีพ',
                            value: _occupation,
                            controller: _occupationController,
                            isEditable: _isEditing,
                          ),
                          _buildProfileDetail(
                            title: 'สถานภาพสมรส',
                            value: _maritalStatus,
                            isEditable: _isEditing,
                            dropdownOptions: maritalStatusesOptions,
                            onDropdownChanged: (val) {
                              setState(() {
                                _maritalStatus = val ?? '';
                              });
                            },
                          ),
                          _buildProfileDetail(
                            title: 'จำนวนบุตร',
                            value: _numberOfChildren,
                            controller: _numberOfChildrenController,
                            isEditable: _isEditing,
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 24),
                          if (_isEditing)
                            Row(
                              children: [
                                Expanded(
                                  child: TextButton(
                                    onPressed: () {
                                      setState(() {
                                        _isEditing = false;
                                      });
                                    },
                                    style: TextButton.styleFrom(
                                      backgroundColor: secondaryColor,
                                      foregroundColor: primaryColor,
                                      minimumSize: const Size(0, 48),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text('Cancel', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: primaryColor)),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: _saveProfileData,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: primaryColor,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(0, 48),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 0,
                                    ),
                                    child: Text('Save', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            ElevatedButton(
                              onPressed: _logoutConfirmation,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              child: Text('Logout', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () => _deleteUser(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD32F2F),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              child: Text('Delete Account', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
