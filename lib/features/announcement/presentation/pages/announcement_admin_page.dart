import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/announcement_api.dart';

const _maxPdfSizeBytes = 10 * 1024 * 1024;

class AnnouncementAdminPage extends StatefulWidget {
  const AnnouncementAdminPage({super.key, required this.api});

  final AnnouncementApi api;

  @override
  State<AnnouncementAdminPage> createState() => _AnnouncementAdminPageState();
}

class _AnnouncementAdminPageState extends State<AnnouncementAdminPage> {
  final _loginFormKey = GlobalKey<FormState>();
  final _uploadFormKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _descriptionController = TextEditingController();
  PlatformFile? _selectedPdf;
  Uint8List? _selectedPdfBytes;
  bool _isLoggingIn = false;
  bool _isUploading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_loginFormKey.currentState!.validate()) return;

    setState(() => _isLoggingIn = true);
    try {
      await widget.api.login(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      setState(() => _passwordController.clear());
    } catch (error) {
      if (mounted) _showMessage('Sign-in failed: ${_cleanError(error)}');
    } finally {
      if (mounted) setState(() => _isLoggingIn = false);
    }
  }

  Future<void> _pickPdf() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (!mounted || files.isEmpty) return;

      final file = files.first;
      final fileSize = await file.length();
      if (!mounted) return;
      if (fileSize == null) {
        _showMessage(
          'Could not read the selected PDF. Please choose it again.',
        );
        return;
      }
      if (fileSize > _maxPdfSizeBytes) {
        _showMessage('Choose a PDF of 10 MB or smaller.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty || bytes.length > _maxPdfSizeBytes) {
        _showMessage(
          'Could not read the selected PDF. Please choose it again.',
        );
        return;
      }
      setState(() {
        _selectedPdf = file;
        _selectedPdfBytes = bytes;
      });
    } on Exception catch (error) {
      if (mounted) {
        _showMessage('Could not select PDF: ${_cleanError(error)}');
      }
    }
  }

  Future<void> _upload() async {
    if (!_uploadFormKey.currentState!.validate()) return;
    final pdf = _selectedPdf;
    final pdfBytes = _selectedPdfBytes;
    if (pdf == null || pdfBytes == null) {
      _showMessage('Select a PDF before uploading.');
      return;
    }

    setState(() => _isUploading = true);
    try {
      await widget.api.uploadAnnouncement(
        description: _descriptionController.text.trim(),
        filename: pdf.name,
        pdfBytes: pdfBytes,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) _showMessage('Upload failed: ${_cleanError(error)}');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _logout() {
    widget.api.logout();
    Navigator.pop(context, false);
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = widget.api.isAuthenticated;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAuthenticated ? 'Post an announcement' : 'Admin sign in'),
        actions: [
          if (isAuthenticated)
            IconButton(
              tooltip: 'Sign out',
              onPressed: _logout,
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      body: SafeArea(
        child: isAuthenticated
            ? _buildUploadForm(context)
            : _buildLoginForm(context),
      ),
    );
  }

  Widget _buildLoginForm(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Icon(
          Icons.admin_panel_settings_outlined,
          size: 42,
          color: colors.primary,
        ),
        const SizedBox(height: 12),
        Text(
          'Admin sign in',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          'Sign in to post or manage campus announcements.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        Form(
          key: _loginFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _usernameController,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter your username.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                onFieldSubmitted: (_) => _login(),
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Enter your password.'
                    : null,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isLoggingIn ? null : _login,
                icon: _isLoggingIn
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login),
                label: Text(_isLoggingIn ? 'Signing in...' : 'Sign in'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUploadForm(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Icon(Icons.campaign_outlined, size: 42, color: colors.primary),
        const SizedBox(height: 12),
        Text(
          'New announcement',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          'Signed in as ${widget.api.adminUsername}',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        Form(
          key: _uploadFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                maxLength: 5000,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'What should students know?',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a description.'
                    : null,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _isUploading ? null : _pickPdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(_selectedPdf?.name ?? 'Choose PDF'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'PDF only · Maximum size 10 MB',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isUploading ? null : _upload,
                icon: _isUploading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_upload_outlined),
                label: Text(_isUploading ? 'Uploading...' : 'Publish'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
