import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class NoteDetailPage extends StatefulWidget {
  final Map<String, dynamic> note;

  const NoteDetailPage({super.key, required this.note});

  @override
  State<NoteDetailPage> createState() => _NoteDetailPageState();
}

class _NoteDetailPageState extends State<NoteDetailPage> with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  
  late TextEditingController _titleController;
  late TextEditingController _descController;
  late TabController _tabController;
  
  bool _isEditing = false;
  final Color _brandColor = const Color(0xFFFF4F6F);
  final Color _textDark = const Color(0xFF2D2D2D);

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note['title']);
    _descController = TextEditingController(text: widget.note['description'] ?? '');
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // --- 1. DELETE FUNCTION ---
  Future<void> _deleteNote() async {
    // Show Confirmation Dialog
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Note?"),
        content: const Text("Are you sure you want to delete this note? This cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), // Cancel
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true), // Confirm
            child: const Text("Delete", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // Perform Delete in Supabase
      await _supabase.from('notes').delete().match({'id': widget.note['id']});
      
      if (mounted) {
        Navigator.pop(context); // Go back to Home Page
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Note deleted successfully.")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error deleting: $e")));
      }
    }
  }

  // Save changes to Supabase
  Future<void> _saveChanges() async {
    try {
      await _supabase.from('notes').update({
        'title': _titleController.text,
        'description': _descController.text,
      }).match({'id': widget.note['id']});
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Changes saved!")),
        );
        setState(() => _isEditing = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      throw 'Could not launch $url';
    }
  }

  @override
  Widget build(BuildContext context) {
    final fileUrl = widget.note['file_url'];
    final content = widget.note['content']; 
    final summaryType = widget.note['summary_type'];
    final isImage = ['JPG', 'PNG', 'JPEG'].contains(summaryType);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF9FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(color: _textDark),
        actions: [
          // --- 2. DELETE BUTTON ---
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
            tooltip: "Delete Note",
            onPressed: _isEditing ? null : _deleteNote, // Disable while editing
          ),
          // EDIT / SAVE BUTTON
          IconButton(
            icon: Icon(_isEditing ? Icons.save_rounded : Icons.edit_rounded, color: _brandColor),
            tooltip: _isEditing ? "Save Changes" : "Edit Note",
            onPressed: () {
              if (_isEditing) {
                _saveChanges();
              } else {
                setState(() => _isEditing = true);
              }
            },
          )
        ],
      ),
      body: Column(
        children: [
          // --- HEADER SECTION (Title & Desc) ---
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                _isEditing 
                  ? TextField(
                      controller: _titleController,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textDark),
                      decoration: const InputDecoration(hintText: "Title", border: InputBorder.none),
                    )
                  : Text(
                      _titleController.text,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textDark),
                    ),
                
                const SizedBox(height: 10),
                
                // Description (User Notes)
                _isEditing
                  ? TextField(
                      controller: _descController,
                      style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
                      decoration: const InputDecoration(hintText: "Add a description...", border: InputBorder.none),
                      maxLines: null,
                    )
                  : Text(
                      _descController.text.isEmpty ? "No description added." : _descController.text,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                    ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // --- TABS ---
          TabBar(
            controller: _tabController,
            labelColor: _brandColor,
            unselectedLabelColor: Colors.grey,
            indicatorColor: _brandColor,
            tabs: const [
              Tab(text: "Summary"),
              Tab(text: "Original"),
            ],
          ),

          // --- TAB CONTENT ---
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. SUMMARY TAB
                SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: MarkdownBody(
                    data: widget.note['summary'] ?? "No summary available.",
                    selectable: true,
                    styleSheet: MarkdownStyleSheet(
                      p: TextStyle(color: _textDark, fontSize: 16, height: 1.5),
                      h1: TextStyle(color: _brandColor, fontWeight: FontWeight.bold),
                      listBullet: TextStyle(color: _brandColor),
                    ),
                  ),
                ),

                // 2. ORIGINAL TAB
                Container(
                  color: Colors.white,
                  child: fileUrl == null 
                      // CASE A: Raw Text Note
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: SelectableText(content ?? "No content.", style: const TextStyle(fontSize: 16)),
                        )
                      : isImage
                          // CASE B: Image
                          ? InteractiveViewer(
                              child: Image.network(
                                fileUrl,
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Center(child: CircularProgressIndicator(color: _brandColor));
                                },
                                errorBuilder: (context, error, stackTrace) => const Center(child: Text("Could not load image")),
                              ),
                            )
                          // CASE C: PDF / Other File
                          : Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.picture_as_pdf_rounded, size: 60, color: Colors.grey.shade400),
                                  const SizedBox(height: 20),
                                  ElevatedButton.icon(
                                    onPressed: () => _launchURL(fileUrl),
                                    icon: const Icon(Icons.open_in_new),
                                    label: const Text("Open File"),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _brandColor,
                                      foregroundColor: Colors.white,
                                    ),
                                  )
                                ],
                              ),
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}