import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';

import '../../services/cloudinary_service.dart';

// ─────────────────────────────────────────────
// MAIN SCREEN
// ─────────────────────────────────────────────
class ComplaintStatusScreen extends StatelessWidget {
  const ComplaintStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "My Complaints",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xff1a1a1a),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "Track and manage your submitted complaints",
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                ),
                const SizedBox(height: 4),
                TabBar(
                  labelColor: Colors.green.shade700,
                  unselectedLabelColor: Colors.grey.shade500,
                  indicatorColor: Colors.green.shade700,
                  indicatorWeight: 2.5,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                  dividerColor: Colors.grey.shade200,
                  tabs: const [
                    Tab(text: "Pending"),
                    Tab(text: "In Progress"),
                    Tab(text: "Resolved"),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          const Expanded(
            child: TabBarView(
              children: [
                ComplaintList(status: "pending"),
                ComplaintList(status: "in-progress"),
                ComplaintList(status: "resolved"),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// COMPLAINT LIST
// ─────────────────────────────────────────────
class ComplaintList extends StatelessWidget {
  final String status;
  const ComplaintList({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("complaints")
          .where("userId", isEqualTo: user!.uid)
          .where("status", isEqualTo: status)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xff4CAF50)),
          );
        }

        final complaints = snapshot.data!.docs;

        if (complaints.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.inbox_rounded,
                  size: 52,
                  color: Colors.grey.shade300,
                ),
                const SizedBox(height: 10),
                Text(
                  "No ${_tabLabel(status).toLowerCase()} complaints",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade400,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          itemCount: complaints.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final doc = complaints[index];
            final data = doc.data() as Map<String, dynamic>;
            return _ComplaintCard(docId: doc.id, data: data, status: status);
          },
        );
      },
    );
  }

  String _tabLabel(String s) {
    switch (s) {
      case "in-progress":
        return "In Progress";
      case "resolved":
        return "Resolved";
      default:
        return "Pending";
    }
  }
}

// ─────────────────────────────────────────────
// COMPLAINT CARD — uniform horizontal layout
// Fixed 80×80 thumbnail on left, content on right
// ─────────────────────────────────────────────
class _ComplaintCard extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;
  final String status;

  const _ComplaintCard({
    required this.docId,
    required this.data,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = data["imageUrl"] as String?;
    final publicId = data["publicId"] as String?;
    final description = (data["description"] ?? "") as String;
    final timestamp = data["timestamp"] as Timestamp?;
    final hasImage = imageUrl != null && imageUrl.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        // ← makes left thumbnail stretch full card height
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Left thumbnail — always 80px wide, full card height ──
            MouseRegion(
              cursor: hasImage
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              child: GestureDetector(
                onTap: hasImage
                    ? () => _openImageViewer(context, imageUrl)
                    : null,
                child: Stack(
                  children: [
                    Container(
                      width: 88,
                      color: Colors.grey.shade100,
                      child: hasImage
                          ? Image.network(
                              imageUrl,
                              width: 88,
                              fit: BoxFit.cover,
                              loadingBuilder: (_, child, p) => p == null
                                  ? child
                                  : Center(
                                      child: SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          color: Colors.grey.shade400,
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ),
                              errorBuilder: (_, _, _) => Center(
                                child: Icon(
                                  Icons.broken_image_rounded,
                                  color: Colors.grey.shade400,
                                  size: 22,
                                ),
                              ),
                            )
                          : Center(
                              child: Icon(
                                Icons.image_not_supported_rounded,
                                color: Colors.grey.shade300,
                                size: 22,
                              ),
                            ),
                    ),

                    // Expand icon — only if image exists
                    if (hasImage)
                      Positioned(
                        bottom: 5,
                        right: 5,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Icon(
                            Icons.open_in_full_rounded,
                            color: Colors.white,
                            size: 10,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // ── Thin divider line ────────────────────────────
            Container(width: 1, color: Colors.grey.shade100),

            // ── Right content ────────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Date
                    if (timestamp != null) ...[
                      Text(
                        _formatDate(timestamp.toDate()),
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade400,
                        ),
                      ),
                      const SizedBox(height: 5),
                    ],

                    // Description
                    Text(
                      description.isNotEmpty
                          ? description
                          : "No description provided",
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: description.isNotEmpty
                            ? const Color(0xff2a2a2a)
                            : Colors.grey.shade400,
                      ),
                    ),

                    // Edit link — pending only
                    if (status == "pending") ...[
                      const SizedBox(height: 10),
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () => showDialog(
                            context: context,
                            builder: (_) => _EditComplaintDialog(
                              docId: docId,
                              oldDescription: description,
                              imageUrl: imageUrl,
                              publicId: publicId,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.edit_rounded,
                                size: 12,
                                color: Colors.green.shade600,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "Edit",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openImageViewer(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: InteractiveViewer(
                panEnabled: true,
                minScale: 0.8,
                maxScale: 4.0,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, p) => p == null
                      ? child
                      : const SizedBox(
                          width: 48,
                          height: 48,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        ),
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.broken_image_rounded,
                    color: Colors.white54,
                    size: 60,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];
    return "${dt.day} ${months[dt.month - 1]} ${dt.year}";
  }
}

// ─────────────────────────────────────────────
// EDIT DIALOG
// ─────────────────────────────────────────────
class _EditComplaintDialog extends StatefulWidget {
  final String docId;
  final String oldDescription;
  final String? imageUrl;
  final String? publicId;

  const _EditComplaintDialog({
    required this.docId,
    required this.oldDescription,
    required this.imageUrl,
    required this.publicId,
  });

  @override
  State<_EditComplaintDialog> createState() => _EditComplaintDialogState();
}

class _EditComplaintDialogState extends State<_EditComplaintDialog> {
  late TextEditingController controller;
  Uint8List? newImage;
  bool removeImage = false;
  bool loading = false;
  String? errorMsg;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.oldDescription);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        newImage = bytes;
        removeImage = false;
      });
    }
  }

  Future<void> save() async {
    setState(() {
      loading = true;
      errorMsg = null;
    });
    try {
      String? imageUrl = widget.imageUrl;
      String? publicId = widget.publicId;

      if (newImage != null) {
        final result = await CloudinaryService.uploadImage(newImage!);
        imageUrl = result!["secure_url"];
        publicId = result["public_id"];
      }
      if (removeImage) {
        imageUrl = null;
        publicId = null;
      }

      await FirebaseFirestore.instance
          .collection("complaints")
          .doc(widget.docId)
          .update({
            "description": controller.text.trim(),
            "imageUrl": imageUrl,
            "publicId": publicId,
          });

      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint(e.toString());
      setState(() {
        errorMsg = "Failed to save. Please try again.";
      });
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final showNew = newImage != null;
    final showExisting =
        !showNew && (widget.imageUrl?.isNotEmpty ?? false) && !removeImage;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        "Edit Complaint",
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionLabel("Description"),
              const SizedBox(height: 6),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: "Describe your complaint...",
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: Color(0xff4CAF50),
                      width: 1.5,
                    ),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),

              const SizedBox(height: 18),
              _sectionLabel("Image"),
              const SizedBox(height: 8),

              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  height: 150,
                  color: Colors.grey.shade100,
                  child: showNew
                      ? Image.memory(
                          newImage!,
                          fit: BoxFit.contain,
                          width: double.infinity,
                        )
                      : showExisting
                      ? Image.network(
                          widget.imageUrl!,
                          fit: BoxFit.contain,
                          width: double.infinity,
                          loadingBuilder: (_, child, p) => p == null
                              ? child
                              : const Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xff4CAF50),
                                  ),
                                ),
                          errorBuilder: (_, _, _) => Center(
                            child: Icon(
                              Icons.broken_image_rounded,
                              color: Colors.grey.shade400,
                              size: 32,
                            ),
                          ),
                        )
                      : Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.image_not_supported_rounded,
                                size: 32,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "No image",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 10),

              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: loading ? null : pickImage,
                    icon: const Icon(Icons.photo_library_rounded, size: 15),
                    label: Text(
                      !showNew && !showExisting ? "Add Image" : "Replace",
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xff4CAF50),
                      side: const BorderSide(color: Color(0xff4CAF50)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
                  if (showNew || showExisting)
                    OutlinedButton.icon(
                      onPressed: loading
                          ? null
                          : () => setState(() {
                              newImage = null;
                              removeImage = true;
                            }),
                      icon: const Icon(Icons.hide_image_rounded, size: 15),
                      label: const Text("Remove"),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade400,
                        side: BorderSide(color: Colors.red.shade300),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),

              if (errorMsg != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: Colors.red.shade400,
                        size: 15,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          errorMsg!,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: loading ? null : () => Navigator.pop(context),
          child: Text("Cancel", style: TextStyle(color: Colors.grey.shade600)),
        ),
        ElevatedButton(
          onPressed: loading ? null : save,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xff4CAF50),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          ),
          child: loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text(
                  "Save Changes",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: Colors.black54,
    ),
  );
}
