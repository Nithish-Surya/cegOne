import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/announcement_api.dart';
import 'announcement_admin_page.dart';

class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({super.key, this.api});

  final AnnouncementApi? api;

  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  late final AnnouncementApi _api;
  late final bool _ownsApi;
  List<Announcement> _announcements = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? AnnouncementApi();
    _ownsApi = widget.api == null;
    _loadAnnouncements();
  }

  @override
  void dispose() {
    if (_ownsApi) _api.close();
    super.dispose();
  }

  Future<void> _loadAnnouncements() async {
    if (!_isLoading) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final announcements = await _api.fetchAnnouncements();
      if (!mounted) return;
      setState(() {
        _announcements = announcements;
        _isLoading = false;
        _error = null;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _openAdminPage() async {
    final published = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(builder: (_) => AnnouncementAdminPage(api: _api)),
    );
    if (!mounted) return;
    setState(() {});
    if (published != true) return;

    await _loadAnnouncements();
    if (mounted) {
      _showMessage(
        _error == null
            ? 'Announcement published.'
            : 'Announcement published, but the list could not be refreshed.',
      );
    }
  }

  Future<void> _deleteAnnouncement(Announcement announcement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete announcement?'),
        content: Text(
          'This will permanently delete "${announcement.pdfFilename}".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    try {
      await _api.deleteAnnouncement(announcement.id);
      if (!mounted) return;
      setState(() {
        _announcements.removeWhere((item) => item.id == announcement.id);
      });
      await _loadAnnouncements();
      if (mounted) {
        _showMessage(
          _error == null
              ? 'Announcement deleted.'
              : 'Announcement deleted, but the list could not be refreshed.',
        );
      }
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {});
      _showMessage('Could not delete announcement: ${_cleanError(error)}');
    }
  }

  Future<void> _openPdf(Announcement announcement) async {
    try {
      final opened = await launchUrl(
        _api.pdfUri(announcement.id),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        _showMessage('Could not open the announcement PDF.');
      }
    } on Exception catch (error) {
      if (mounted) {
        _showMessage(
          'Could not open the announcement PDF: '
          '${error.toString().replaceFirst('Exception: ', '')}',
        );
      }
    }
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Announcements'),
        actions: [
          IconButton(
            tooltip: _api.isAuthenticated ? 'Admin tools' : 'Admin sign in',
            onPressed: _openAdminPage,
            icon: Icon(
              _api.isAuthenticated
                  ? Icons.admin_panel_settings_outlined
                  : Icons.login,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadAnnouncements,
        child: _buildAnnouncementList(context),
      ),
    );
  }

  Widget _buildAnnouncementList(BuildContext context) {
    if (_isLoading && _announcements.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.65,
            child: const Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }

    if (_error != null && _announcements.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.65,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 40),
                    const SizedBox(height: 12),
                    Text('Could not load announcements.\n$_error'),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _loadAnnouncements,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (_announcements.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.65,
            child: const Center(
              child: Text('No announcements yet. Pull down to refresh.'),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: _announcements.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final announcement = _announcements[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.campaign_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        announcement.createdAt
                            .toLocal()
                            .toString()
                            .split('.')
                            .first,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  announcement.description,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openPdf(announcement),
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: Text(announcement.pdfFilename),
                      ),
                    ),
                    if (_api.isAuthenticated) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Delete announcement',
                        onPressed: () => _deleteAnnouncement(announcement),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
