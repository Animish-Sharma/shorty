import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart'; //
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:notes/ui/user/DigitalPage.dart';
import 'package:notes/ui/user/NoteDetailPage.dart';
import 'package:notes/ui/user/ScanUploadPage.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _supabase = Supabase.instance.client;

  // Friendly Colors
  final Color _primaryAccent = const Color(0xFFFF4F6F);
  final Color _softBackground = const Color(0xFFFFF9FA);
  final Color _cardBackground = Colors.white;
  final Color _darkText = const Color(0xFF2D2D2D);
  final Color _mutedText = const Color(0xFF8A8A8A);

  late Future<List<Map<String, dynamic>>> _notesFuture;

  @override
  void initState() {
    super.initState();
    _refreshNotes();
  }

  void _refreshNotes() {
    setState(() {
      _notesFuture = _fetchNotes();
    });
  }

  Future<List<Map<String, dynamic>>> _fetchNotes() async {
    try {
      final response = await _supabase
          .from('notes')
          .select()
          .order('created_at', ascending: false)
          .limit(10);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint("Error fetching notes: $e");
      return [];
    }
  }

  String _getUserName() {
    final user = _supabase.auth.currentUser;
    return user?.userMetadata?['full_name'] ?? "Friend";
  }

  // --- NEW: Delete Note Function ---
  Future<void> _deleteNote(String id) async {
    try {
      await _supabase.from('notes').delete().match({'id': id});
      _refreshNotes(); // Refresh list immediately
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Note deleted")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  // --- NEW: Quick Edit Dialog ---
  Future<void> _showEditDialog(Map<String, dynamic> note) async {
    final titleController = TextEditingController(text: note['title']);
    final descController = TextEditingController(text: note['description'] ?? '');

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Shorty"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: "Title"),
            ),
            TextField(
              controller: descController,
              decoration: const InputDecoration(labelText: "Description"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _supabase.from('notes').update({
                  'title': titleController.text,
                  'description': descController.text,
                }).match({'id': note['id']});
                
                Navigator.pop(context);
                _refreshNotes(); // Refresh list to show new title
              } catch (e) {
                print(e);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: _primaryAccent, foregroundColor: Colors.white),
            child: const Text("Save"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _softBackground,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => _refreshNotes(),
          color: _primaryAccent,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 30),

                  // 1. HEADER
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _getGreeting(),
                            style: TextStyle(
                              color: _mutedText, fontSize: 16, fontWeight: FontWeight.w500
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            "${_getUserName()}!",
                            style: TextStyle(
                              color: _darkText, fontSize: 28, fontWeight: FontWeight.bold
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () async {
                          await _supabase.auth.signOut();
                          if (mounted) {
                             Navigator.of(context).popUntil((route) => route.isFirst);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: _primaryAccent.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 5))
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: _primaryAccent.withOpacity(0.1),
                            child: Icon(Icons.logout_rounded, color: _primaryAccent, size: 20),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // 2. HERO SECTION
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _primaryAccent.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Got messy notes?",
                                style: TextStyle(color: _darkText, fontSize: 20, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Let's turn them into neat summaries instantly!",
                                style: TextStyle(color: _mutedText, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Icon(Icons.auto_awesome_mosaic_rounded, size: 80, color: _primaryAccent.withOpacity(0.5)),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  Text("Start Summarizing", style: TextStyle(color: _darkText, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 15),

                  // 3. ACTIONS
                  Row(
                    children: [
                      Expanded(
                        child: _buildActionCard(
                          title: "Scan Notes",
                          subtitle: "Handwritten",
                          icon: Icons.camera_alt_rounded,
                          bgColor: const Color(0xFFE3F2FD),
                          iconColor: const Color(0xFF1E88E5),
                          onTap: () async {
                             await Navigator.push(
                               context,
                               MaterialPageRoute(builder: (context) => const ScanUploadPage()),
                             );
                             _refreshNotes();
                          },
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: _buildActionCard(
                          title: "Upload / Text",
                          subtitle: "PDF, Image, Text",
                          icon: Icons.note_add_rounded,
                          bgColor: const Color(0xFFE8F5E9),
                          iconColor: const Color(0xFF43A047),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const DigitalUploadPage()),
                            );
                            _refreshNotes(); 
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 35),

                  // 4. RECENT SHORTIES
                  Text("Recent Shorties", style: TextStyle(color: _darkText, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),

                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: _notesFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(child: Padding(padding: const EdgeInsets.all(20), child: CircularProgressIndicator(color: _primaryAccent)));
                      }
                      
                      final notes = snapshot.data ?? [];
                      
                      if (notes.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(30),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
                          child: Column(
                            children: [
                              Icon(Icons.notes_rounded, color: Colors.grey.shade300, size: 40),
                              const SizedBox(height: 10),
                              Text("No summaries yet. Create one above!", style: TextStyle(color: _mutedText)),
                            ],
                          ),
                        );
                      }

                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: notes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 15),
                        itemBuilder: (context, index) {
                          final note = notes[index];
                          return _buildRecentItemCard(note, index);
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return "Good Morning,";
    if (hour < 17) return "Good Afternoon,";
    return "Good Evening,";
  }

  Widget _buildActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color bgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _cardBackground,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 15, offset: const Offset(0, 8))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 30),
            ),
            const SizedBox(height: 20),
            Text(title, style: TextStyle(color: _darkText, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(color: _mutedText, fontSize: 13)),
          ],
        ),
      ),
    );
  }

// --- UPDATED CARD WITH SWIPE LEFT ---
  Widget _buildRecentItemCard(Map<String, dynamic> note, int index) {
    return Slidable(
      // Changing 'startActionPane' to 'endActionPane' enables Swipe Left
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        children: [
          // EDIT ACTION
          SlidableAction(
            onPressed: (context) => _showEditDialog(note),
            backgroundColor: Colors.blueAccent,
            foregroundColor: Colors.white,
            icon: Icons.edit,
            label: 'Edit',
          ),
          // DELETE ACTION
          SlidableAction(
            onPressed: (context) => _deleteNote(note['id']),
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
            icon: Icons.delete,
            label: 'Delete',
            // Rounded corners on the right side for a polished look
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(15), 
              bottomRight: Radius.circular(15)
            ),
          ),
        ],
      ),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => NoteDetailPage(note: note),
            ),
          ).then((_) => _refreshNotes());
        },
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: _cardBackground,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.05),
                blurRadius: 5,
                offset: const Offset(0, 2),
              )
            ],
          ),
          child: Row(
            children: [
              Container(
                height: 50, width: 50,
                decoration: BoxDecoration(
                  color: index % 2 == 0 ? const Color(0xFFFFF0E1) : const Color(0xFFE1F5FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.description_rounded, color: index % 2 == 0 ? Colors.orange : Colors.blueAccent),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note['title'] ?? 'Untitled Note', 
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: _darkText, fontWeight: FontWeight.bold, fontSize: 15)
                    ),
                    const SizedBox(height: 4),
                    Text(
                      note['summary_type'] ?? 'TEXT', 
                      style: TextStyle(color: _mutedText, fontSize: 12)
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded, color: _mutedText), // Changed icon to point left hinting at swipe
            ],
          ),
        ),
      ),
    );
  }
}