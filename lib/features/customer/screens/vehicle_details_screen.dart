import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/constants/service_types.dart';
import '../../../core/theme/app_theme.dart';
import 'driver_list_screen.dart';

/// Vehicle Details Screen - Step 2 of Booking Flow (Dark Luxury Grid Design)
class VehicleDetailsScreen extends ConsumerStatefulWidget {
  final LatLng pickup;
  final LatLng dropoff;

  const VehicleDetailsScreen({
    super.key,
    required this.pickup,
    required this.dropoff,
  });

  @override
  ConsumerState<VehicleDetailsScreen> createState() =>
      _VehicleDetailsScreenState();
}

class _VehicleDetailsScreenState extends ConsumerState<VehicleDetailsScreen> {
  final _plateController = TextEditingController();
  final _modelController = TextEditingController();
  String? _selectedCarType;

  @override
  void dispose() {
    _plateController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  void _searchDrivers() {
    if (_selectedCarType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء اختيار نوع المركبة')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DriverListScreen(
          pickup: widget.pickup,
          dropoff: widget.dropoff,
          carType: _selectedCarType!,
          customerVehiclePlate: _plateController.text.trim().isNotEmpty
              ? _plateController.text.trim()
              : null,
          customerVehicleModel: _modelController.text.trim().isNotEmpty
              ? _modelController.text.trim()
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('اختر المركبة')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Text(
                    'اختر نوع مركبتك',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'حدد نوع المركبة التي تحتاج سطحة لها',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Vehicle Type Grid
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.2,
                        ),
                    itemCount: ServiceTypes.all.length,
                    itemBuilder: (context, index) {
                      final type = ServiceTypes.all[index];
                      final isSelected = _selectedCarType == type;
                      return _VehicleTypeCard(
                        type: type,
                        isSelected: isSelected,
                        onTap: () => setState(() => _selectedCarType = type),
                      );
                    },
                  ),
                  const SizedBox(height: 28),

                  // Vehicle Details Section
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppTheme.cardDecoration,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'بيانات مركبتك',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                  ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: AppTheme.radiusSmall,
                              ),
                              child: Text(
                                'اختياري',
                                style: TextStyle(
                                  color: AppTheme.primaryBlue,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _modelController,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'الشركة المصنعة',
                                  hintText: 'مثال: تويوتا',
                                  prefixIcon: const Icon(
                                    Icons.directions_car_outlined,
                                    size: 20,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _plateController,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                ),
                                textDirection: TextDirection.ltr,
                                decoration: InputDecoration(
                                  labelText: 'رقم اللوحة',
                                  hintText: 'مثال: أ ب ج 1234',
                                  prefixIcon: const Icon(
                                    Icons.pin_outlined,
                                    size: 20,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Button
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            decoration: BoxDecoration(
              color: AppTheme.navBg,
              border: Border(
                top: BorderSide(color: AppTheme.cardBorder, width: 0.5),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _searchDrivers,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('متابعة', style: TextStyle(fontSize: 16)),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Individual vehicle type card in the grid
class _VehicleTypeCard extends StatelessWidget {
  final String type;
  final bool isSelected;
  final VoidCallback onTap;

  const _VehicleTypeCard({
    required this.type,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final imagePath = ServiceTypes.getImageAsset(type);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: isSelected
            ? AppTheme.glowCard(glowColor: AppTheme.primaryBlue)
            : AppTheme.cardDecoration,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (imagePath != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  imagePath,
                  height: 56,
                  fit: BoxFit.contain,
                  errorBuilder: (_, e, s) => Icon(
                    ServiceTypes.getIcon(type),
                    size: 36,
                    color: isSelected
                        ? AppTheme.primaryBlue
                        : AppTheme.textSecondary,
                  ),
                ),
              )
            else
              Icon(
                ServiceTypes.getIcon(type),
                size: 36,
                color: isSelected
                    ? AppTheme.primaryBlue
                    : AppTheme.textSecondary,
              ),
            const SizedBox(height: 6),
            Text(
              type,
              style: TextStyle(
                color: isSelected ? AppTheme.primaryBlue : AppTheme.textPrimary,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
