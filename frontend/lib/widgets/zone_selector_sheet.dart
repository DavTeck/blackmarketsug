import 'package:material_ui/material_ui.dart';

import '../models/delivery_zone.dart';

Future<DeliveryZone?> showZoneSelectorSheet({
  required BuildContext context,
  required List<DeliveryZone> zones,
  required DeliveryZone? selectedZone,
}) {
  return showModalBottomSheet<DeliveryZone>(
    context: context,
    backgroundColor: const Color(0xFF14141C),
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      final theme = Theme.of(context);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Nationwide Delivery Zone',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Select your region to estimate shipping fees and arrival times.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white60,
                ),
              ),
              const SizedBox(height: 16),
              if (zones.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'No delivery zones available yet.',
                      style: TextStyle(color: Colors.white60),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: zones.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final zone = zones[index];
                      final isSelected = selectedZone?.id == zone.id;
                      return Material(
                        color: isSelected
                            ? theme.colorScheme.primary.withValues(alpha: 0.14)
                            : const Color(0xFF1C1C26),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : Colors.white10,
                          ),
                        ),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          onTap: () => Navigator.of(context).pop(zone),
                          leading: Icon(
                            isSelected
                                ? Icons.check_circle_rounded
                                : Icons.location_on_outlined,
                            color: isSelected
                                ? theme.colorScheme.primary
                                : Colors.white60,
                          ),
                          title: Text(
                            zone.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${zone.citiesCovered}\nETA: ${zone.estimatedDays}',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                          isThreeLine: true,
                          trailing: Text(
                            '\$${zone.deliveryFee.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
