import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:read_pdf_text/read_pdf_text.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:notes/controllers/gemini_service.dart';

class ScanUploadPage extends StatefulWidget {
  const ScanUploadPage({super.key});

  @override
  State<ScanUploadPage> createState() => _ScanUploadPageState();
}

class _ScanUploadPageState extends State<ScanUploadPage> {
  final GeminiService _geminiService = GeminiService();
  final SupabaseClient _supabase = Supabase.instance.client;
  
  // NEW: Controller for custom prompt
  final TextEditingController _promptController = TextEditingController();

  List<PlatformFile> _selectedFiles = [];
  String _summary = "";
  bool _isLoading = false;
  bool _isSaving = false;

  final Color _brandColor = const Color(0xFFFF4F6F);
  final Color _bgSoft = const Color(0xFFFFF9FA);
  final Color _textDark = const Color(0xFF2D2D2D);

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'png', 'jpeg', 'pdf'],
      allowMultiple: true, 
      withData: true,      
    );

    if (result != null) {
      setState(() {
        _selectedFiles.addAll(result.files);
        _summary = ""; 
      });
    }
  }

  Future<void> _processNotes() async {
    if (_selectedFiles.isEmpty) return;
    
    setState(() => _isLoading = true);
    
    List<Uint8List> imagesToSend = [];
    StringBuffer extractedPdfText = StringBuffer();
    
    // Get custom prompt
    String? userPrompt = _promptController.text.trim().isEmpty ? null : _promptController.text.trim();

    try {
      for (var file in _selectedFiles) {
        String ext = file.extension?.toLowerCase() ?? '';
        if (ext == 'pdf') {
          if (kIsWeb) {
            extractedPdfText.writeln("[Web PDF: ${file.name} skipped]");
          } else if (file.path != null) {
            try {
               String text = await ReadPdfText.getPDFtext(file.path!);
               extractedPdfText.writeln(text);
            } catch (e) { print("$e"); }
          }
        } else if (file.bytes != null) {
          imagesToSend.add(file.bytes!);
        }
      }

      // PASS CUSTOM PROMPT
      final response = await _geminiService.summarizeHandwriting(
        imagesToSend, 
        extractedPdfText.toString(),
        customPrompt: userPrompt, // <--- HERE
      );
      
      setState(() => _summary = response ?? "No summary generated.");

    } catch (e) {
      setState(() => _summary = "Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveNote() async {
    if (_selectedFiles.isEmpty || _summary.isEmpty) return;
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    setState(() => _isSaving = true);

    try {
      final mainFile = _selectedFiles.first;
      final String fileExt = mainFile.extension ?? 'file';
      final String filePath = '$userId/${DateTime.now().millisecondsSinceEpoch}_scan.$fileExt';
      
      if (mainFile.bytes != null) {
        await _supabase.storage.from('note_files').uploadBinary(
          filePath, mainFile.bytes!,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
        );
      }

      final String fileUrl = _supabase.storage.from('note_files').getPublicUrl(filePath);

      await _supabase.from('notes').insert({
        'user_id': userId,
        'title': "Scan: ${mainFile.name}",
        'summary': _summary,
        'summary_type': 'SCAN',
        'file_url': fileUrl,
        'description': "Custom Instructions: ${_promptController.text}",
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Scan saved!")));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _removeFile(PlatformFile file) {
    setState(() => _selectedFiles.remove(file));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgSoft,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(color: _textDark),
        title: Text("Scan Notes", style: TextStyle(color: _textDark, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: _isLoading ? null : _pickFiles,
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _brandColor.withOpacity(0.3), width: 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_rounded, size: 40, color: _brandColor),
                    const SizedBox(height: 8),
                    Text("Add Photos / PDFs", style: TextStyle(color: _brandColor, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),

            if (_selectedFiles.isNotEmpty)
              SizedBox(
                height: 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _selectedFiles.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final file = _selectedFiles[index];
                    final isPdf = file.extension?.toLowerCase() == 'pdf';
                    
                    return Stack(
                      children: [
                        Container(
                          width: 100,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: Colors.grey.shade200),
                            image: (file.bytes != null && !isPdf)
                                ? DecorationImage(image: MemoryImage(file.bytes!), fit: BoxFit.cover, opacity: 0.8)
                                : null,
                          ),
                          child: Center(child: isPdf ? const Icon(Icons.picture_as_pdf, color: Colors.redAccent) : null),
                        ),
                        Positioned(
                          right: 0, top: 0,
                          child: GestureDetector(
                            onTap: () => _removeFile(file),
                            child: const CircleAvatar(radius: 12, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 14, color: Colors.white)),
                          ),
                        )
                      ],
                    );
                  },
                ),
              ),

            const SizedBox(height: 20),
            
            // --- NEW: CUSTOM PROMPT FIELD ---
            TextField(
              controller: _promptController,
              decoration: InputDecoration(
                labelText: "Additional Prompt (Optional)",
                hintText: "e.g. 'Identify diagrams', 'Summarize math formulas'",
                prefixIcon: Icon(Icons.edit_note, color: _brandColor),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 20),

            if (_selectedFiles.isNotEmpty)
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _processNotes,
                icon: _isLoading 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.auto_awesome),
                label: Text(_isLoading ? "Reading Handwriting..." : "Generate Summary"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _brandColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),

            const SizedBox(height: 30),

            if (_summary.isNotEmpty) ...[
              Text("Summary", style: TextStyle(color: _textDark, fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: MarkdownBody(data: _summary),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 55,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveNote,
                  style: ElevatedButton.styleFrom(backgroundColor: _brandColor, foregroundColor: Colors.white),
                  child: _isSaving 
                     ? const CircularProgressIndicator(color: Colors.white) 
                     : const Text("Save Scan", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              )
            ],
          ],
        ),
      ),
    );
  }
}