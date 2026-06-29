import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/service_types.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';

/// شاشة اختيار نوع الحمولة للسائق
class CargoTypeScreen extends ConsumerStatefulWidget {
  const CargoTypeScreen({super.key});

  @override
  ConsumerState<CargoTypeScreen> createState() => _CargoTypeScreenState();
}

class _CargoTypeScreenState extends ConsumerState<CargoTypeScreen> {
  final Set<String> _selectedTypes = {};
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentTypes();
  }

  Future<void> _loadCurrentTypes() async {
    try {
      final profile = ref.read(authControllerProvider).profile;
      if (profile != null) {
        // vehicle_types is stored as comma-separated string or array
        final vehicleTypes = profile['vehicle_types'];
        final vehicleType = profile['vehicle_type'];

        if (vehicleTypes != null && vehicleTypes is List) {
          _selectedTypes.addAll(vehicleTypes.map((e) => e.toString()));
        } else if (vehicleTypes != null &&
            vehicleTypes is String &&
            vehicleTypes.isNotEmpty) {
          _selectedTypes.addAll(vehicleTypes.split(',').map((e) => e.trim()));
        } else if (vehicleType != null && vehicleType.toString().isNotEmpty) {
          // Fallback: use old single vehicle_type
          _selectedTypes.add(vehicleType.toString());
        }
      }
    } catch (e) {
      debugPrint('Error loading cargo types: $e');
    }

    if (mounted) setState(() => _isLoading = false);
  }

  bool get _allSelected => _selectedTypes.length == ServiceTypes.all.length;

  void _toggleAll() {
    setState(() {
      if (_allSelected) {
        _selectedTypes.clear();
      } else {
        _selectedTypes.addAll(ServiceTypes.all);
      }
    });
  }

  void _toggleType(String type) {
    setState(() {
      if (_selectedTypes.contains(type)) {
        _selectedTypes.remove(type);
      } else {
        _selectedTypes.add(type);
      }
    });
  }

  Future<void> _save() async {
    if (_selectedTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء اختيار نوع حمولة واحد على الأقل')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;

      // Save as comma-separated string in vehicle_type and list in vehicle_types
      final typesString = _selectedTypes.join(',');

      await Supabase.instance.client
          .from('profiles')
          .update({
            'vehicle_type': typesString,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);

      // Refresh profile in auth controller
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(vehicleType: typesString);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ أنواع الحمولة بنجاح ✅'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('نوع الحمولة')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Select All Header
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: InkWell(
                    onTap: _toggleAll,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: _allSelected
                            ? AppTheme.primaryBlue.withValues(alpha: 0.15)
                            : AppTheme.cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _allSelected
                              ? AppTheme.primaryBlue
                              : AppTheme.cardBorder,
                          width: 2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _allSelected
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                            color: _allSelected
                                ? AppTheme.primaryBlue
                                : AppTheme.textMuted,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'اختيار الكل',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _allSelected
                                  ? AppTheme.primaryBlue
                                  : AppTheme.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryBlue.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${_selectedTypes.length}/${ServiceTypes.all.length}',
                              style: TextStyle(
                                color: AppTheme.primaryBlue,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Vehicle Types Grid
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                    itemCount: ServiceTypes.all.length,
                    itemBuilder: (context, index) {
                      final type = ServiceTypes.all[index];
                      final isSelected = _selectedTypes.contains(type);
                      final imagePath = ServiceTypes.getImageAsset(type);

                      return GestureDetector(
                        onTap: () => _toggleType(type),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primaryBlue.withValues(alpha: 0.12)
                                : AppTheme.cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primaryBlue
                                  : AppTheme.cardBorder,
                              width: isSelected ? 2.5 : 1.5,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppTheme.primaryBlue.withValues(
                                        alpha: 0.2,
                                      ),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Stack(
                            children: [
                              // Content
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Vehicle Image
                                  if (imagePath != null)
                                    Expanded(
                                      flex: 3,
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Image.asset(
                                          imagePath,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    )
                                  else
                                    Expanded(
                                      flex: 3,
                                      child: Icon(
                                        ServiceTypes.getIcon(type),
                                        size: 60,
                                        color: isSelected
                                            ? AppTheme.primaryBlue
                                            : AppTheme.textMuted,
                                      ),
                                    ),

                                  // Type Name
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: 12,
                                      left: 8,
                                      right: 8,
                                    ),
                                    child: Text(
                                      type,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: isSelected
                                            ? AppTheme.primaryBlue
                                            : AppTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              // Checkmark
                              Positioned(
                                top: 8,
                                left: 8,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.primaryBlue
                                        : Colors.transparent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? AppTheme.primaryBlue
                                          : AppTheme.cardBorder,
                                      width: 2,
                                    ),
                                  ),
                                  child: isSelected
                                      ? const Icon(
                                          Icons.check,
                                          size: 16,
                                          color: Colors.white,
                                        )
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Save Button
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          disabledBackgroundColor: AppTheme.primaryBlue
                              .withValues(alpha: 0.5),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'حفظ',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
