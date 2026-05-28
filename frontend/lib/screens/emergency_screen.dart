import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../services/emergency_provider.dart';
import '../models/emergency_contact_model.dart';
import '../models/medical_info_model.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Medical Info Controllers
  final _conditionsController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _medicationsController = TextEditingController();
  final _bloodGroupController = TextEditingController();
  final _doctorContactController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<EmergencyProvider>(context, listen: false);
      provider.fetchContacts();
      provider.fetchMedicalInfo().then((_) {
        if (provider.medicalInfo != null) {
          _conditionsController.text = provider.medicalInfo!.medicalConditions;
          _allergiesController.text = provider.medicalInfo!.allergies;
          _medicationsController.text = provider.medicalInfo!.currentMedications;
          _bloodGroupController.text = provider.medicalInfo!.bloodGroup;
          _doctorContactController.text = provider.medicalInfo!.doctorContact;
        }
      });
    });
  }

  @override
  void dispose() {
    _conditionsController.dispose();
    _allergiesController.dispose();
    _medicationsController.dispose();
    _bloodGroupController.dispose();
    _doctorContactController.dispose();
    super.dispose();
  }

  Future<void> _makeEmergencyCall(String number) async {
    final Uri url = Uri.parse('tel:$number');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  void _showAddContactDialog([EmergencyContact? contact]) {
    final nameController = TextEditingController(text: contact?.name);
    final relationshipController = TextEditingController(text: contact?.relationship);
    final phoneController = TextEditingController(text: contact?.phoneNumber);
    final emailController = TextEditingController(text: contact?.email);
    final notesController = TextEditingController(text: contact?.notes);
    bool isPrimary = contact?.isPrimary ?? false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 32,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                contact == null ? 'New Contact' : 'Edit Contact',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              _buildModernField('Name', nameController, Icons.person_outline),
              const SizedBox(height: 16),
              _buildModernField('Relationship', relationshipController, Icons.family_restroom_outlined),
              const SizedBox(height: 16),
              _buildModernField('Phone', phoneController, Icons.phone_outlined, keyboardType: TextInputType.phone),
              const SizedBox(height: 16),
              _buildModernField('Email', emailController, Icons.email_outlined, keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 8),
              SwitchListTile(
                title: const Text('Primary Emergency Contact', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('This person is called first in crisis'),
                value: isPrimary,
                activeColor: Colors.red,
                onChanged: (v) => setState(() => isPrimary = v),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () async {
                    final newContact = EmergencyContact(
                      id: contact?.id,
                      name: nameController.text,
                      relationship: relationshipController.text,
                      phoneNumber: phoneController.text,
                      email: emailController.text,
                      notes: notesController.text,
                      isPrimary: isPrimary,
                    );

                    final provider = Provider.of<EmergencyProvider>(context, listen: false);
                    final messenger = ScaffoldMessenger.of(context);
                    bool success;
                    
                    if (contact == null) {
                      success = await provider.addContact(newContact);
                    } else {
                      success = await provider.updateContact(contact.id!, newContact);
                    }

                    if (mounted) {
                      if (success) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(contact == null ? 'Contact saved successfully' : 'Contact updated'),
                            backgroundColor: Colors.green,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        Navigator.pop(context);
                      } else {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(provider.error ?? 'Failed to save contact'),
                            backgroundColor: Colors.red,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(contact == null ? 'Save Contact' : 'Update'),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernField(String label, TextEditingController controller, IconData icon, {TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.grey.shade400),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = Provider.of<EmergencyProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildSliverAppBar(theme),
          SliverToBoxAdapter(
            child: AnimationLimiter(
              child: Column(
                children: AnimationConfiguration.toStaggeredList(
                  duration: const Duration(milliseconds: 375),
                  childAnimationBuilder: (widget) => SlideAnimation(
                    verticalOffset: 50.0,
                    child: FadeInAnimation(child: widget),
                  ),
                  children: [
                    _buildCrisisControl(provider),
                    _buildSettingsSection(provider),
                    _buildContactsSection(provider),
                    _buildMedicalSection(provider),
                    const SizedBox(height: 120),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 100),
        child: FloatingActionButton.extended(
          onPressed: () => _showAddContactDialog(),
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add_rounded),
          label: const Text('Add Contact', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(ThemeData theme) {
    return SliverAppBar(
      expandedHeight: 240,
      pinned: true,
      stretch: true,
      backgroundColor: Colors.red.shade700,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground, StretchMode.blurBackground],
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Colors.red.shade400, Colors.red.shade800],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -50,
                top: -50,
                child: Icon(Icons.emergency_rounded, size: 200, color: Colors.white.withOpacity(0.1)),
              ),
              const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: 40),
                    Icon(Icons.shield_rounded, size: 60, color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Emergency Ready',
                      style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1),
                    ),
                    Text(
                      'Your safety system is active',
                      style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCrisisControl(EmergencyProvider provider) {
    return Container(
      margin: const EdgeInsets.all(24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.red.shade50.withOpacity(0.5),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Icon(Icons.bolt_rounded, color: Colors.red),
              SizedBox(width: 8),
              Text('QUICK RESPONSE', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildCrisisButton(
                  'SOS Call',
                  Icons.phone_in_talk_rounded,
                  Colors.red,
                  () => _makeEmergencyCall('108'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildCrisisButton(
                  'Share Live',
                  Icons.share_location_rounded,
                  Colors.orange.shade800,
                  () => Share.share('URGENT: I need help. My live tracking: https://maps.google.com/?q=12.9716,77.5946'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCrisisButton(String label, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6))],
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsSection(EmergencyProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Advanced Settings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.grey.shade100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Response Timer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        Text('Time to cancel before auto-call', style: TextStyle(color: Colors.grey, fontSize: 11)),
                      ],
                    ),
                    Text('${provider.emergencyDelay}s', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 18)),
                  ],
                ),
                const SizedBox(height: 8),
                Slider(
                  value: provider.emergencyDelay.toDouble(),
                  min: 10,
                  max: 120,
                  divisions: 11,
                  activeColor: Colors.red,
                  inactiveColor: Colors.red.withOpacity(0.1),
                  onChanged: (v) => provider.updateEmergencyDelay(v.toInt()),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      provider.triggerTestEmergency();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Test Active: Go to Home Screen to see the banner'),
                          backgroundColor: Colors.blue,
                        ),
                      );
                    },
                    icon: const Icon(Icons.bug_report_outlined),
                    label: const Text('TEST EMERGENCY SYSTEM'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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

  Widget _buildContactsSection(EmergencyProvider provider) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Trusted Contacts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text('${provider.contacts.length} Total', style: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 16),
          if (provider.contacts.isEmpty)
            _buildEmptyState('No emergency contacts yet')
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: provider.contacts.length,
              itemBuilder: (context, index) {
                final contact = provider.contacts[index];
                return _buildContactTile(contact, provider);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildContactTile(EmergencyContact contact, EmergencyProvider provider) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: contact.isPrimary ? Colors.red.shade50 : Colors.blue.shade50,
          child: Icon(contact.isPrimary ? Icons.star_rounded : Icons.person_rounded, color: contact.isPrimary ? Colors.red : Colors.blue),
        ),
        title: Text(contact.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(contact.relationship, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.phone_outlined, color: Colors.grey),
              onPressed: () => _makeEmergencyCall(contact.phoneNumber),
            ),
            PopupMenuButton(
              icon: const Icon(Icons.more_vert, color: Colors.grey),
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
              ],
              onSelected: (v) {
                if (v == 'edit') _showAddContactDialog(contact);
                if (v == 'delete') provider.deleteContact(contact.id!);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMedicalSection(EmergencyProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Medical Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.shade900,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Column(
              children: [
                _buildInfoRow('Conditions', _conditionsController),
                _buildInfoRow('Allergies', _allergiesController),
                _buildInfoRow('Medications', _medicationsController),
                _buildInfoRow('Blood', _bloodGroupController, isLast: true),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: TextButton(
                    onPressed: () async {
                       final info = MedicalInfo(
                        id: provider.medicalInfo?.id,
                        medicalConditions: _conditionsController.text,
                        allergies: _allergiesController.text,
                        currentMedications: _medicationsController.text,
                        bloodGroup: _bloodGroupController.text,
                        doctorContact: _doctorContactController.text,
                      );
                      await provider.saveMedicalInfo(info);
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Medical history updated')));
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white10,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Update Medical Profile'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, TextEditingController controller, {bool isLast = false}) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(flex: 2, child: Text(label, style: const TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold))),
            Expanded(
              flex: 5,
              child: TextField(
                controller: controller,
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                decoration: const InputDecoration(border: InputBorder.none, isDense: true),
              ),
            ),
            const Icon(Icons.edit_rounded, color: Colors.white10, size: 14),
          ],
        ),
        if (!isLast) Divider(color: Colors.white.withOpacity(0.05), height: 24),
      ],
    );
  }

  Widget _buildEmptyState(String msg) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          Icon(Icons.folder_off_rounded, color: Colors.grey.shade300, size: 40),
          const SizedBox(height: 12),
          Text(msg, style: TextStyle(color: Colors.grey.shade400, fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
