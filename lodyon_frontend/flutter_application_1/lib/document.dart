import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';

class DocumentRecordPage extends StatefulWidget {
  const DocumentRecordPage({Key? key}) : super(key: key);

  @override
  State<DocumentRecordPage> createState() => _DocumentRecordPageState();
}

class _DocumentRecordPageState extends State<DocumentRecordPage> {
  final List<String> categories = [
    'Personal and Family',
    'Savings, Insurance and Investment',
    'Donation',
    'Government Stimulus Projects',
    'Others',
  ];

  Map<String, List<FileData>> filesByCategory = {
    'Personal and Family': [
      FileData(name: 'ID Card Copy.pdf', addedDate: DateTime.now().subtract(const Duration(days: 2))),
    ],
    'Savings, Insurance and Investment': [
      FileData(name: 'Fund Statement.pdf', addedDate: DateTime.now().subtract(const Duration(days: 5))),
      FileData(name: 'Life Insurance Policy.jpg', addedDate: DateTime.now().subtract(const Duration(days: 1))),
    ],
    'Donation': [],
    'Government Stimulus Projects': [],
    'Others': [
      FileData(name: 'SampleDocument1.docx', addedDate: DateTime.now().subtract(const Duration(days: 3))),
      FileData(name: 'SampleImage.png', addedDate: DateTime.now().subtract(const Duration(days: 7))),
    ],
  };

  final Color primaryColor = const Color(0xFF356859); // deep green
  final Color secondaryColor = const Color(0xFFF5F5F5); // off-white
  final Color backgroundColor = const Color(0xFFFFFFFF); // white
  final Color textColor = const Color(0xFF222222); // dark gray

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
          'Upload File',
          style: GoogleFonts.sarabun(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: categories.map((category) {
                final files = filesByCategory[category] ?? [];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: secondaryColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category,
                        style: GoogleFonts.sarabun(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                      ),
                      const SizedBox(height: 10),
                      if (files.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            'No files in this category',
                            style: GoogleFonts.sarabun(fontSize: 14, color: textColor.withOpacity(0.5)),
                          ),
                        )
                      else
                        Column(
                          children: files.map((file) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                              decoration: BoxDecoration(
                                color: backgroundColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: primaryColor.withOpacity(0.15)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.insert_drive_file, color: primaryColor),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        _showFileDetail(context, file);
                                      },
                                      onDoubleTap: () async {
                                        final newName = await _showRenameDialog(context, file.name);
                                        if (newName != null && newName.trim().isNotEmpty) {
                                          setState(() {
                                            final idx = files.indexOf(file);
                                            filesByCategory[category]![idx] = FileData(name: newName.trim(), addedDate: file.addedDate);
                                          });
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('Renamed file to "$newName" successfully', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white))),
                                          );
                                        }
                                      },
                                      child: Text(
                                        file.name,
                                        style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w500, color: textColor),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _formatDate(file.addedDate),
                                    style: GoogleFonts.sarabun(fontSize: 14, color: textColor.withOpacity(0.7)),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () {
                                      _confirmDelete(context, category, file);
                                    },
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(Icons.close, color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: primaryColor,
        child: const Icon(Icons.upload_file, color: Colors.white),
        onPressed: () async {
          String? selectedCategory;

          await showDialog(
            context: context,
            builder: (context) {
              return StatefulBuilder(builder: (context, setStateDialog) {
                return AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  title: Text('Select category for new file', style: GoogleFonts.sarabun(fontWeight: FontWeight.bold, color: textColor)),
                  content: SizedBox(
                    width: double.maxFinite,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DropdownButtonFormField<String>(
                          value: selectedCategory,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: primaryColor.withOpacity(0.2)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: primaryColor.withOpacity(0.2)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: primaryColor, width: 2),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          hint: Text('Select category', style: GoogleFonts.sarabun(fontSize: 14, color: textColor.withOpacity(0.7))),
                          isExpanded: true,
                          items: categories.map((category) {
                            return DropdownMenuItem(
                              value: category,
                              child: Text(category, style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: textColor)),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setStateDialog(() {
                              selectedCategory = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: secondaryColor,
                        foregroundColor: primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: Text('ยกเลิก', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: primaryColor)),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        if (selectedCategory == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Please select a category first', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white))),
                          );
                          return;
                        }

                        Navigator.pop(context);
                        final result = await FilePicker.platform.pickFiles(
                          type: FileType.any,
                          allowMultiple: true,
                        );

                        if (result == null) return;

                        setState(() {
                          final now = DateTime.now();
                          for (final file in result.files) {
                            filesByCategory[selectedCategory!]!.add(
                              FileData(name: file.name, addedDate: now),
                            );
                          }
                        });

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Added file to category "$selectedCategory" successfully', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white))),
                        );
                      },
                      child: Text('เพิ่มไฟล์', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                    ),
                  ],
                );
              });
            },
          );
        },
      ),
    );
  }

  void _showFileDetail(BuildContext context, FileData file) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('File Details', style: GoogleFonts.sarabun(fontWeight: FontWeight.bold, color: textColor)),
        content: Text('File name: ${file.name}\nAdded date: ${_formatDate(file.addedDate)}', style: GoogleFonts.sarabun(color: textColor)),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: secondaryColor,
              foregroundColor: primaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(context),
            child: Text('Close', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: primaryColor)),
          ),
        ],
      ),
    );
  }

  Future<String?> _showRenameDialog(BuildContext context, String currentName) {
    final controller = TextEditingController(text: currentName);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit File Name', style: GoogleFonts.sarabun(fontWeight: FontWeight.bold, color: textColor)),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'New file name',
            labelStyle: GoogleFonts.sarabun(fontSize: 14, color: textColor.withOpacity(0.7)),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor.withOpacity(0.2)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor.withOpacity(0.2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor, width: 2),
            ),
          ),
          autofocus: true,
          style: GoogleFonts.sarabun(color: textColor),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: secondaryColor,
              foregroundColor: primaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: primaryColor)),
          ),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(context, controller.text);
            },
            child: Text('Save', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, String category, FileData file) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm Delete', style: GoogleFonts.sarabun(fontWeight: FontWeight.bold, color: textColor)),
        content: Text('Do you want to delete the file "${file.name}"?', style: GoogleFonts.sarabun(color: textColor)),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: secondaryColor,
              foregroundColor: primaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: primaryColor)),
          ),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: Colors.red.shade400,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              setState(() {
                filesByCategory[category]!.remove(file);
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Deleted file "${file.name}" successfully', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white))),
              );
            },
            child: Text('Delete', style: GoogleFonts.sarabun(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2,'0')}/${date.month.toString().padLeft(2,'0')}/${date.year}';
  }
}

class FileData {
  final String name;
  final DateTime addedDate;

  FileData({required this.name, required this.addedDate});
}
