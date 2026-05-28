import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_filex/open_filex.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import '../models/report_model.dart';
import '../services/api_service.dart';
import '../config/api_config.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<HealthReport> _allReports = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  ReportCategory? _selectedFilter;
  final int _patientId = 1; // Consistent with other screens

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchReports();
  }

  Future<void> _fetchReports() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final reports = await Provider.of<ApiService>(context, listen: false).getReports(_patientId);
      if (mounted) {
        setState(() {
          _allReports = reports;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load medical reports. Tap to retry.';
        });
      }
    }
  }

  List<HealthReport> get _filteredReports {
    return _allReports.where((r) {
      final matchesSearch = r.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          r.provider.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          r.summary.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesFilter = _selectedFilter == null || r.category == _selectedFilter;
      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(theme),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   _buildActionButtons(theme),
                   const SizedBox(height: 24),
                   _buildSearchAndFilter(theme),
                ],
              ),
            ),
          ),
          SliverFillRemaining(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                        const SizedBox(height: 16),
                        ElevatedButton(onPressed: _fetchReports, child: const Text('RETRY')),
                      ],
                    ),
                  )
                : Column(
                  children: [
                    TabBar(
                      controller: _tabController,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 13),
                      indicatorColor: theme.colorScheme.primary,
                      indicatorSize: TabBarIndicatorSize.label,
                      dividerColor: Colors.transparent,
                      tabs: const [
                        Tab(text: 'Stored Files'),
                        Tab(text: 'AI Statistics'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildReportList(isGenerated: false),
                          _buildReportList(isGenerated: true),
                        ],
                      ),
                    ),
                  ],
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(ThemeData theme) {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 2,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        title: Text(
          'Medical Vault',
          style: GoogleFonts.outfit(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        centerTitle: false,
      ),
    );
  }

  Widget _buildActionButtons(ThemeData theme) {
    return Row(
      children: [
        _buildActionCard(
          theme,
          'Upload',
          'Add new report',
          Icons.file_upload_outlined,
          theme.colorScheme.primary,
          _uploadReport,
        ),
        const SizedBox(width: 16),
        _buildActionCard(
          theme,
          'Analyze',
          'Get AI summary',
          Icons.auto_awesome_outlined,
          const Color(0xFF9C27B0),
          _generateReport,
        ),
      ],
    );
  }

  Widget _buildActionCard(ThemeData theme, String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color.withOpacity(0.12), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndFilter(ThemeData theme) {
    return Column(
      children: [
        TextField(
          onChanged: (val) => setState(() => _searchQuery = val),
          decoration: InputDecoration(
            hintText: 'Search by provider or title...',
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.grey[200]!, width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.grey[100]!, width: 1),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
               _buildFilterChip('All', _selectedFilter == null, () => setState(() => _selectedFilter = null)),
               ...ReportCategory.values.map((cat) {
                 final label = cat.toString().split('.').last;
                 return Padding(
                   padding: const EdgeInsets.only(left: 8.0),
                   child: _buildFilterChip(label, _selectedFilter == cat, () => setState(() => _selectedFilter = cat)),
                 );
               }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, bool isSelected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.black87 : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: isSelected ? Colors.transparent : Colors.grey[200]!),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildReportList({required bool isGenerated}) {
    final reports = _filteredReports.where((r) => r.isGenerated == isGenerated).toList();

    if (reports.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Opacity(
              opacity: 0.3,
              child: Image.network('https://cdn-icons-png.flaticon.com/512/3200/3200021.png', width: 120),
            ),
            const SizedBox(height: 24),
            Text(
              isGenerated ? 'No AI summaries yet' : 'No reports found',
              style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      itemCount: reports.length,
      itemBuilder: (context, index) {
        final r = reports[index];
        return _buildReportCard(r);
      },
    );
  }

  Widget _buildReportCard(HealthReport r) {
    final theme = Theme.of(context);
    final categoryColor = _getCategoryColor(r.category);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _viewReport(r),
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: categoryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_getCategoryIcon(r.category), color: categoryColor, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, letterSpacing: -0.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          r.provider,
                          style: TextStyle(color: Colors.grey[500], fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  _buildStatusChip(r.status),
                ],
              ),
              if (r.summary.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    r.summary,
                    style: TextStyle(color: Colors.grey[700], fontSize: 13, height: 1.4),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 14, color: Colors.grey[400]),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            DateFormat('MMM d, yyyy h:mm a').format(r.date),
                            style: TextStyle(color: Colors.grey[400], fontSize: 11),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _shareReport(r),
                    icon: const Icon(Icons.ios_share_rounded, size: 20),
                    color: theme.colorScheme.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 4),
                  TextButton.icon(
                    onPressed: () => _viewReport(r),
                    icon: const Icon(Icons.arrow_forward_ios_rounded, size: 12),
                    label: Text(r.isGenerated ? 'READ MORE' : 'OPEN'),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                      textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    final isAbnormal = status.toLowerCase() == 'abnormal';
    final color = isAbnormal ? Colors.red : Colors.green[600]!;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
      ),
    );
  }

  // --- Helpers ---

  Color _getCategoryColor(ReportCategory cat) {
    switch (cat) {
      case ReportCategory.Laboratory: return const Color(0xFF2196F3);
      case ReportCategory.Imaging: return const Color(0xFFFF9800);
      case ReportCategory.Prescription: return const Color(0xFF4CAF50);
      case ReportCategory.Consultation: return const Color(0xFFE91E63);
      case ReportCategory.Vaccination: return const Color(0xFF00BCD4);
      case ReportCategory.Summary: return const Color(0xFF673AB7);
      default: return Colors.grey;
    }
  }

  IconData _getCategoryIcon(ReportCategory cat) {
    switch (cat) {
      case ReportCategory.Laboratory: return Icons.science_rounded;
      case ReportCategory.Imaging: return Icons.portrait_rounded;
      case ReportCategory.Prescription: return Icons.medication_rounded;
      case ReportCategory.Consultation: return Icons.medical_services_rounded;
      case ReportCategory.Vaccination: return Icons.vaccines_rounded;
      case ReportCategory.Summary: return Icons.insights_rounded;
      default: return Icons.description_rounded;
    }
  }

  // --- ACTIONS ---

  Future<void> _generateReport() async {
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final success = await apiService.generateReport(_patientId);
      if (success) {
        _fetchReports();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('AI Summary generated successfully'),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              backgroundColor: Colors.green[600],
            ),
          );
          _tabController.animateTo(1); // Switch to statistics tab
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to generate report')));
    }
  }

  Future<void> _uploadReport() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'png', 'doc', 'docx'],
    );

    if (result != null) {
      final file = result.files.single;
      _showUploadDialog(file);
    }
  }

  void _showUploadDialog(PlatformFile file) {
    final titleController = TextEditingController(text: file.name);
    final providerController = TextEditingController();
    ReportCategory category = ReportCategory.Laboratory;
    bool uploading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 24),
                const Text('Report Details', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('File: ${file.name}', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                const SizedBox(height: 24),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Report Title', prefixIcon: Icon(Icons.title)),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: providerController,
                  decoration: const InputDecoration(labelText: 'Healthcare Provider', prefixIcon: Icon(Icons.local_hospital_rounded)),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<ReportCategory>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category_rounded)),
                  items: ReportCategory.values.map((c) => DropdownMenuItem(value: c, child: Text(c.toString().split('.').last))).toList(),
                  onChanged: (val) => setModalState(() => category = val!),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: uploading ? null : () async {
                      setModalState(() => uploading = true);
                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      final navigator = Navigator.of(context);
                      
                      final success = await Provider.of<ApiService>(context, listen: false).uploadReport(
                        file.path!,
                        {
                          'patient_id': _patientId.toString(),
                          'title': titleController.text,
                          'provider': providerController.text,
                          'category': category.toString().split('.').last,
                        },
                      );
                      
                      if (!mounted) return;
                      
                      if (success) {
                        navigator.pop();
                        _fetchReports();
                        scaffoldMessenger.showSnackBar(const SnackBar(content: Text('Report uploaded successfully')));
                      } else {
                         setModalState(() => uploading = false);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: uploading 
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('UPLOAD REPORT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _viewReport(HealthReport report) async {
    if (report.isGenerated) {
       _showSummaryDialog(report);
       return;
    }

    if (report.fileUrl.isEmpty) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No file path provided')));
       return;
    }

    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final baseUrl = ApiConfig.baseUrl;
      final cleanPath = report.fileUrl.startsWith('/') ? report.fileUrl.substring(1) : report.fileUrl;
      final fullUrl = report.fileUrl.startsWith('http') ? report.fileUrl : '$baseUrl/$cleanPath';
      
      debugPrint('📥 Downloading report from: $fullUrl');
      
      final response = await http.get(Uri.parse(fullUrl));
      
      if (!mounted) return;
      Navigator.pop(context); // Hide loading
      
      if (response.statusCode == 200) {
        final directory = await getApplicationDocumentsDirectory();
        final fileName = report.fileUrl.split('/').last;
        final file = File('${directory.path}/$fileName');
        
        await file.writeAsBytes(response.bodyBytes);
        
        debugPrint('📂 Opening local file: ${file.path}');
        final result = await OpenFilex.open(file.path);
        
        if (result.type != ResultType.done && mounted) {
           ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open file: ${result.message}')));
        }
      } else {
        throw Exception('Failed to download file: ${response.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        if (Navigator.canPop(context)) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    }
  }

  void _showSummaryDialog(HealthReport report) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(report.title),
        content: SingleChildScrollView(child: Text(report.summary, style: const TextStyle(height: 1.5))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CLOSE')),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  Future<void> _shareReport(HealthReport report) async {
    await Share.share('${report.title} from ${report.provider}\n\nSummary: ${report.summary}');
  }
}
