import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'club_event_model.dart';
import 'club_admin_service.dart';

class ClubAdminPage extends StatefulWidget {
  const ClubAdminPage({super.key});

  @override
  State<ClubAdminPage> createState() => _ClubAdminPageState();
}

class _ClubAdminPageState extends State<ClubAdminPage> {
  final _formKey = GlobalKey<FormState>();
  final _eventNameController = TextEditingController();
  final _clubNameController = TextEditingController();
  final _registerUrlController = TextEditingController();

  DateTime? _selectedDate;
  File? _posterImage;
  String? _posterBase64;
  bool _isSubmitting = false;

  final ImagePicker _picker = ImagePicker();
  final ClubAdminService _adminService = ClubAdminService();

  Future<void> _pickPosterImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _posterImage = File(pickedFile.path);
        _posterBase64 = base64Encode(bytes);
      });
    }
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_posterImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a Poster Image.')),
      );
      return;
    }

    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an Event Date.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final newEvent = ClubEvent(
      posterPath: _posterImage!.path,
      posterBase64: _posterBase64,
      eventName: _eventNameController.text.trim(),
      organisingClub: _clubNameController.text.trim(),
      eventDate: _selectedDate!,
      registerUrl: _registerUrlController.text.trim(),
    );

    final success = await _adminService.uploadEventTuple(newEvent);

    setState(() => _isSubmitting = false);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Event tuple saved successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      _formKey.currentState!.reset();
      _eventNameController.clear();
      _clubNameController.clear();
      _registerUrlController.clear();
      setState(() {
        _posterImage = null;
        _posterBase64 = null;
        _selectedDate = null;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to upload event to database.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _eventNameController.dispose();
    _clubNameController.dispose();
    _registerUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CEG ONE - Club Admin'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Poster Image Picker
              GestureDetector(
                onTap: _pickPosterImage,
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                  child: _posterImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            _posterImage!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                          ),
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate, size: 48, color: Colors.grey),
                            SizedBox(height: 8),
                            Text('Tap to upload Event Poster'),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. Event Name
              TextFormField(
                controller: _eventNameController,
                decoration: const InputDecoration(
                  labelText: 'Event Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.event),
                ),
                validator: (value) =>
                    (value == null || value.trim().isEmpty) ? 'Enter event name' : null,
              ),
              const SizedBox(height: 16),

              // 3. Club Organising It
              TextFormField(
                controller: _clubNameController,
                decoration: const InputDecoration(
                  labelText: 'Club Organising It',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.groups),
                ),
                validator: (value) =>
                    (value == null || value.trim().isEmpty) ? 'Enter organising club' : null,
              ),
              const SizedBox(height: 16),

              // 4. Event Date
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Event Date',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(
                    _selectedDate == null
                        ? 'Select Date'
                        : '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}',
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 5. Register URL
              TextFormField(
                controller: _registerUrlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Register URL',
                  hintText: 'https://...',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.link),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter registration URL';
                  }
                  final uri = Uri.tryParse(value.trim());
                  if (uri == null || !uri.hasScheme) {
                    return 'Enter a valid URL (e.g., https://example.com)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Submit Button
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Publish Event', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
