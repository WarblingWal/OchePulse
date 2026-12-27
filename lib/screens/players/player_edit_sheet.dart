import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_theme.dart';
import '../../models/group_model.dart';
import '../../models/player_model.dart';
import '../../services/firebase_service.dart';

class PlayerEditSheet extends StatefulWidget {
  final PlayerModel? existingPlayer;
  final VoidCallback? onDeleted;

  const PlayerEditSheet({super.key, this.existingPlayer, this.onDeleted});

  @override
  State<PlayerEditSheet> createState() => _PlayerEditSheetState();
}

class _PlayerEditSheetState extends State<PlayerEditSheet> {
  final _firebaseService = FirebaseService();
  final _picker = ImagePicker();
  late final TextEditingController _nameController;
  late final TextEditingController _taglineController;

  late Color _selectedColor;
  Uint8List? _pickedImageBytes;
  bool _linkToMyDevice = true;
  bool _isSaving = false;

  bool get _isEditing => widget.existingPlayer != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingPlayer?.name ?? '',
    );
    _taglineController = TextEditingController(
      text: widget.existingPlayer?.tagline ?? '',
    );
    _selectedColor = widget.existingPlayer != null
        ? Color(widget.existingPlayer!.colorValue)
        : AppColors.playerPalette.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _taglineController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final XFile? file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      maxHeight: 600,
      imageQuality: 80,
    );
    if (file != null) {
      final bytes = await file.readAsBytes();
      setState(() => _pickedImageBytes = bytes);
    }
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a player name first!')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (_isEditing) {
        await _firebaseService.updatePlayerProfile(
          playerId: widget.existingPlayer!.id,
          name: name,
          tagline: _taglineController.text,
          colorValue: _selectedColor.toARGB32(),
          newImageBytes: _pickedImageBytes,
        );
      } else {
        await _firebaseService.createPlayer(
          name: name,
          tagline: _taglineController.text,
          colorValue: _selectedColor.toARGB32(),
          linkToMyDevice: _linkToMyDevice,
          imageBytes: _pickedImageBytes,
        );
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save profile: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _confirmDeletePlayer() async {
    final player = widget.existingPlayer;
    if (player == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgMid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete ${player.name}?'),
        content: const Text(
          'This will permanently remove this player profile from the current group.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.crimson,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Player'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isSaving = true);
      try {
        await _firebaseService.deletePlayer(player.id);
        if (mounted) {
          Navigator.of(context).pop();
          widget.onDeleted?.call();
        }
      } finally {
        if (mounted) {
          setState(() => _isSaving = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final existingUrl = widget.existingPlayer?.photoUrl ?? '';

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
            decoration: BoxDecoration(
              color: AppColors.bgMid.withValues(alpha: 0.92),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(
                color: _selectedColor.withValues(alpha: 0.4),
                width: 1.4,
              ),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _isEditing ? 'Edit Player Profile' : 'New Group Player',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Photo Picker Circle
                    GestureDetector(
                      onTap: _pickPhoto,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _selectedColor,
                                width: 2.5,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 46,
                              backgroundColor: _selectedColor.withValues(
                                alpha: 0.2,
                              ),
                              backgroundImage: _pickedImageBytes != null
                                  ? MemoryImage(_pickedImageBytes!)
                                  : (existingUrl.isNotEmpty
                                            ? NetworkImage(existingUrl)
                                            : null)
                                        as ImageProvider?,
                              child:
                                  (_pickedImageBytes == null &&
                                      existingUrl.isEmpty)
                                  ? Icon(
                                      Icons.person_rounded,
                                      size: 46,
                                      color: _selectedColor,
                                    )
                                  : null,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _selectedColor,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              size: 18,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap photo to upload',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Name Input
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: 'Player Name / Nickname',
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.06),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Tagline Input
                    TextField(
                      controller: _taglineController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText:
                            'Personal Tagline (e.g. Double 16 Specialist)',
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.06),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    // Link to Personal Academy & Badges Toggle (when creating)
                    if (!_isEditing) ...[
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: _selectedColor,
                        title: const Text(
                          'This is my personal profile',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          'Syncs your 90-Task Academy PBs & Badges across all your groups',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                        ),
                        value: _linkToMyDevice,
                        onChanged: (v) => setState(() => _linkToMyDevice = v),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Signature Colour Picker
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Signature Theme Colour',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: AppColors.playerPalette.map((color) {
                        final isChosen =
                            color.toARGB32() == _selectedColor.toARGB32();
                        return GestureDetector(
                          onTap: () => setState(() => _selectedColor = color),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isChosen
                                    ? Colors.white
                                    : Colors.transparent,
                                width: 3,
                              ),
                              boxShadow: isChosen
                                  ? [
                                      BoxShadow(
                                        color: color.withValues(alpha: 0.6),
                                        blurRadius: 12,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: isChosen
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.black,
                                    size: 22,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedColor,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.black,
                                ),
                              )
                            : Text(
                                _isEditing ? 'Save Changes' : 'Add to Group',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),

                    // Admin-Only Delete Player Button
                    if (_isEditing)
                      StreamBuilder<GroupModel?>(
                        stream: _firebaseService.watchCurrentGroup(),
                        builder: (context, snapshot) {
                          final group = snapshot.data;
                          final isAdmin =
                              group == null ||
                              group.adminDeviceId.isEmpty ||
                              group.adminDeviceId ==
                                  FirebaseService.currentDeviceId;

                          if (!isAdmin) {
                            return const SizedBox.shrink();
                          }

                          return Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Column(
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  child: TextButton.icon(
                                    onPressed: _isSaving
                                        ? null
                                        : () async {
                                            final newCode =
                                                await _firebaseService
                                                    .regeneratePlayerClaimCode(
                                                      widget.existingPlayer!.id,
                                                    );
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'New Claim Code for ${widget.existingPlayer!.name}: $newCode',
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                    icon: const Icon(
                                      Icons.vpn_key_rounded,
                                      color: AppColors.cyan,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'Generate New Claim Code (Admin Only)',
                                      style: TextStyle(
                                        color: AppColors.cyan,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: double.infinity,
                                  child: TextButton.icon(
                                    onPressed: _isSaving
                                        ? null
                                        : _confirmDeletePlayer,
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppColors.crimson,
                                      size: 20,
                                    ),
                                    label: const Text(
                                      'Delete Player (Admin Only)',
                                      style: TextStyle(
                                        color: AppColors.crimson,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
