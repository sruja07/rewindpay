import 'package:flutter/material.dart';
import '../models/dashboard_models.dart';
import '../services/dashboard_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/gradient_button.dart';

/// Trusted Contacts screen showing mock safety contacts and an Add flow.
class TrustedContactsScreen extends StatefulWidget {
  TrustedContactsScreen({
    super.key,
    DashboardRepository? repository,
  }) : _repository = repository ?? MockDashboardRepository.instance;

  final DashboardRepository _repository;

  @override
  State<TrustedContactsScreen> createState() => _TrustedContactsScreenState();
}

class _TrustedContactsScreenState extends State<TrustedContactsScreen> {
  Future<void> _openAddContactSheet() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _AddTrustedContactSheet(
        onSave: (name, phone, relationship) {
          widget._repository.addTrustedContact(
            name: name,
            phone: phone,
            relationship: relationship,
          );
        },
      ),
    );

    if (mounted && added == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Trusted contact added (sandbox).'),
          backgroundColor: AppColors.safeGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.deepPurple),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Trusted Contacts',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: _openAddContactSheet,
            icon: const Icon(
              Icons.person_add_alt_1_rounded,
              size: 18,
              color: AppColors.primaryViolet,
            ),
            label: const Text(
              'Add',
              style: TextStyle(
                color: AppColors.primaryViolet,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<List<TrustedContact>>(
          valueListenable: widget._repository.trustedContacts,
          builder: (context, contacts, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.softLavender,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.accentLavender.withValues(alpha: 0.7),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.deepPurple,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Trusted contacts can receive alerts in future builds if a high-pressure payment is flagged. Sample contacts shown below.',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                for (final contact in contacts) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.softLavender,
                          child: Text(
                            contact.name.isEmpty
                                ? '?'
                                : contact.name[0].toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.deepPurple,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      contact.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.text,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.softLavender,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      contact.relationship,
                                      style: const TextStyle(
                                        color: AppColors.deepPurple,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                contact.phone,
                                style: const TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: contact.notifyOnRisk,
                          activeTrackColor: AppColors.primaryViolet,
                          onChanged: (value) {
                            widget._repository
                                .toggleTrustedContactAlert(contact.id, value);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 8),
                GradientPrimaryButton(
                  label: 'Add Trusted Contact',
                  icon: const Icon(
                    Icons.person_add_alt_1_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  onPressed: _openAddContactSheet,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AddTrustedContactSheet extends StatefulWidget {
  const _AddTrustedContactSheet({required this.onSave});

  final void Function(String name, String phone, String relationship) onSave;

  @override
  State<_AddTrustedContactSheet> createState() =>
      _AddTrustedContactSheetState();
}

class _AddTrustedContactSheetState extends State<_AddTrustedContactSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _relationshipController =
      TextEditingController(text: 'Family');

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    widget.onSave(
      _nameController.text.trim(),
      _phoneController.text.trim(),
      _relationshipController.text.trim(),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Trusted Contact',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              AuthTextField(
                controller: _nameController,
                label: 'Contact name',
                hintText: 'e.g. Ananya Rao',
                icon: Icons.person_outline,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Contact name is required';
                  }
                  return null;
                },
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 14),
              AuthTextField(
                controller: _phoneController,
                label: 'Mobile number',
                hintText: '+91 98765 43210',
                keyboardType: TextInputType.phone,
                icon: Icons.phone_outlined,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Mobile number is required';
                  }
                  final digits = value.replaceAll(RegExp(r'[^\d]'), '');
                  if (digits.length < 10 || digits.length > 15) {
                    return 'Enter a valid mobile number';
                  }
                  return null;
                },
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 14),
              AuthTextField(
                controller: _relationshipController,
                label: 'Relationship',
                hintText: 'e.g. Sister, Parent, Friend',
                icon: Icons.group_outlined,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Relationship is required';
                  }
                  return null;
                },
                textInputAction: TextInputAction.done,
                onFieldSubmitted: _save,
              ),
              const SizedBox(height: 20),
              GradientPrimaryButton(
                label: 'Save Contact',
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
