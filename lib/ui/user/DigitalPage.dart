import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:read_pdf_text/read_pdf_text.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:notes/controllers/gemini_service.dart';

class DigitalUploadPage extends StatefulWidget {
  const DigitalUploadPage({super.key});

  @override
  State<DigitalUploadPage> createState() => _DigitalUploadPageState();
}

class _DigitalUploadPageState extends State<DigitalUploadPage> {
  final GeminiService _geminiService = GeminiService();
  final SupabaseClient _supabase = Supabase.instance.client;
  
  final TextEditingController _textInputController = TextEditingController();
  final TextEditingController _promptController = TextEditingController(); // <--- NEW CONTROLLER

  int _uploadMode = 0; 
  List<PlatformFile> _pickedFiles = []; 
  
  String _summary = "";
  bool _isLoading = false;
  bool _isSaving = false;

  final Color _brandColor = const Color(0xFFFF4F6F);
  final Color _bgSoft = const Color(0xFFFFF9FA);
  final Color _textDark = const Color(0xFF2D2D2D);

  @override
  void dispose() {
    _textInputController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  // --- LOGIC: PROCESS INPUT ---
  Future<void> _processInput() async {
    setState(() { _isLoading = true; _summary = ""; });
    String? generatedText;
    
    // Get the custom prompt (if any)
    String? userPrompt = _promptController.text.trim().isEmpty ? null : _promptController.text.trim();

    try {
      if (_uploadMode == 0) {
        // FILE MODE
        if (_pickedFiles.isEmpty) return;
        List<Uint8List> images = [];
        StringBuffer contextText = StringBuffer();

        for (var file in _pickedFiles) {
          String ext = file.extension?.toLowerCase() ?? '';
          if (ext == 'pdf') {
            if (kIsWeb) {
               contextText.writeln("[Web PDF: ${file.name} skipped]");
            } else if (file.path != null) {
               try {
                 String text = await ReadPdfText.getPDFtext(file.path!);
                 contextText.writeln(text);
               } catch (e) { debugPrint("$e"); }
            }
          } else if (file.bytes != null) {
            images.add(file.bytes!);
          }
        }
        // Pass custom prompt here
        generatedText = await _geminiService.summarizeHandwriting(images, contextText.toString(), customPrompt: userPrompt);
      
      } else {
        // TEXT MODE
        final text = _textInputController.text;
        if (text.isNotEmpty) {
          // Pass custom prompt here
          generatedText = await _geminiService.summarizeText(text, customPrompt: userPrompt);
        }
      }
    } catch (e) {
      generatedText = "Error: $e";
    }

    setState(() {
      _summary = generatedText ?? "Could not generate summary.";
      _isLoading = false;
    });
  }

  Future<void> _pickFiles() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'png', 'jpeg'],
      withData: true, 
      allowMultiple: true,
    );
    if (result != null) {
      setState(() {
        _pickedFiles.addAll(result.files);
        _summary = "";
      });
    }
  }

  void _removeFile(PlatformFile file) {
    setState(() => _pickedFiles.remove(file));
  }

  Future<void> _saveNote() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    setState(() => _isSaving = true);

    try {
      String? fileUrl;
      String title;
      String type;
      String? originalContent;
      String description = "";

      if (_uploadMode == 0 && _pickedFiles.isNotEmpty) {
        final mainFile = _pickedFiles.first;
        final String fileExt = mainFile.extension ?? 'file';
        final String filePath = '$userId/${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        
        if (mainFile.bytes != null) {
          await _supabase.storage.from('note_files').uploadBinary(
            filePath, mainFile.bytes!,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
          );
          fileUrl = _supabase.storage.from('note_files').getPublicUrl(filePath);
        }
        title = mainFile.name + (_pickedFiles.length > 1 ? " +${_pickedFiles.length - 1}" : "");
        type = fileExt.toUpperCase();
        description = "Summarized with instructions: ${_promptController.text}";
      } else {
        title = "Text Note ${DateTime.now().minute}"; 
        type = "TEXT";
        originalContent = _textInputController.text;
        description = "Summarized with instructions: ${_promptController.text}";
      }

      await _supabase.from('notes').insert({
        'user_id': userId,
        'title': title,
        'summary': _summary,
        'summary_type': type,
        'file_url': fileUrl,
        'content': originalContent,
        'description': description,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Saved!")));
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint(e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgSoft,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(color: _textDark),
        title: Text("Digital Upload", style: TextStyle(color: _textDark, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Expanded(child: _buildToggleBtn("Upload Files", 0)),
                  Expanded(child: _buildToggleBtn("Paste Text", 1)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (_uploadMode == 0) ...[
              GestureDetector(
                onTap: _isLoading ? null : _pickFiles,
                child: Container(
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _brandColor.withOpacity(0.3), width: 2),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cloud_upload_rounded, size: 50, color: _brandColor),
                      const SizedBox(height: 10),
                      Text("Tap to add PDF or Images", style: TextStyle(color: _textDark, fontWeight: FontWeight.bold)),
                      if (_pickedFiles.isNotEmpty)
                        Text("${_pickedFiles.length} selected", style: TextStyle(color: _brandColor, fontSize: 12)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 15),
              if (_pickedFiles.isNotEmpty)
                SizedBox(
                  height: 80,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _pickedFiles.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final file = _pickedFiles[index];
                      final isPdf = file.extension?.toLowerCase() == 'pdf';
                      return Stack(
                        children: [
                          Container(
                            width: 80,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade300),
                              image: (file.bytes != null && !isPdf) 
                                ? DecorationImage(image: MemoryImage(file.bytes!), fit: BoxFit.cover, opacity: 0.8)
                                : null
                            ),
                            child: Center(child: isPdf ? const Icon(Icons.picture_as_pdf, color: Colors.redAccent) : null),
                          ),
                          Positioned(
                            top: 0, right: 0,
                            child: GestureDetector(
                              onTap: () => _removeFile(file),
                              child: const CircleAvatar(radius: 10, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 12, color: Colors.white)),
                            ),
                          )
                        ],
                      );
                    },
                  ),
                ),
            ] else
              TextField(
                controller: _textInputController,
                maxLines: 8,
                decoration: InputDecoration(
                  hintText: "Paste your text here to summarize...",
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                ),
              ),

            const SizedBox(height: 20),
            
            // --- NEW: CUSTOM PROMPT FIELD ---
            TextField(
              controller: _promptController,
              decoration: InputDecoration(
                labelText: "Custom Instructions (Optional)",
                hintText: "e.g., 'Focus on dates', 'Summarize in 5 lines'",
                prefixIcon: Icon(Icons.psychology_alt, color: _brandColor),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: _isLoading || (_uploadMode==0 && _pickedFiles.isEmpty) ? null : _processInput,
              style: ElevatedButton.styleFrom(
                backgroundColor: _brandColor, 
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
              ),
              child: _isLoading 
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text(_uploadMode == 0 ? "Summarize Files" : "Summarize Text"),
            ),

            const SizedBox(height: 30),

            if (_summary.isNotEmpty) ...[
              Text("Gemini Summary", style: TextStyle(color: _textDark, fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
                child: MarkdownBody(data: _summary),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 55,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveNote,
                  style: ElevatedButton.styleFrom(backgroundColor: _brandColor, foregroundColor: Colors.white),
                  child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text("Save Note", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              )
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildToggleBtn(String title, int index) {
    final isSelected = _uploadMode == index;
    return GestureDetector(
      onTap: () => setState(() { _uploadMode = index; _summary = ""; _pickedFiles.clear(); _textInputController.clear(); }),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: isSelected ? _brandColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Center(
          child: Text(title, style: TextStyle(color: isSelected ? _brandColor : Colors.grey, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}