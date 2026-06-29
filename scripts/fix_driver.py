import os

# fix driver history
path1 = 'd:/satthaapp3/satthaapp3/lib/features/driver/screens/driver_trips_history_screen.dart'
with open(path1, 'r', encoding='utf-8') as f:
    text1 = f.read()

text1 = text1.replace("import '../../../core/widgets/offline_screen.dart';", "import '../../../core/widgets/offline_screen.dart';\nimport '../../../core/utils/extensions.dart';")
text1 = text1.replace("const Text('رحلاتي')", "Text(context.tr('رحلاتي', 'My Trips'))")
text1 = text1.replace("text: 'جارية'", "text: context.tr('جارية', 'Ongoing')")
text1 = text1.replace("text: 'معلقة'", "text: context.tr('معلقة', 'Pending')")
text1 = text1.replace("'لا توجد رحلات جارية'", "context.tr('لا توجد رحلات جارية', 'No ongoing trips')")
text1 = text1.replace("'لا توجد رحلات معلقة'", "context.tr('لا توجد رحلات معلقة', 'No pending trips')")
text1 = text1.replace("'${price.toStringAsFixed(0)} درهم'", "'${price.toStringAsFixed(0)} ${context.tr('درهم', 'AED')}'")
text1 = text1.replace("status.arabicName", "status.getName(context)")
text1 = text1.replace("return 'إكمال الدفع';", "return context.tr('إكمال الدفع', 'Complete Payment');")
text1 = text1.replace("return 'تتبع الرحلة';", "return context.tr('تتبع الرحلة', 'Track Trip');")
text1 = text1.replace("return 'متابعة الطلب';", "return context.tr('متابعة الطلب', 'Track Order');")
text1 = text1.replace("return 'تأكيد السحب';", "return context.tr('تأكيد السحب', 'Confirm Lift');")
text1 = text1.replace("return 'تأكيد التسليم';", "return context.tr('تأكيد التسليم', 'Confirm Dropoff');")
text1 = text1.replace("return 'بدء الرحلة';", "return context.tr('بدء الرحلة', 'Start Trip');")

text1 = text1.replace("?? 'السائق'", "?? context.tr('السائق', 'Driver')")
text1 = text1.replace("_detailRow('السعر'", "_detailRow(context.tr('السعر', 'Price')")
text1 = text1.replace("_detailRow('التاريخ'", "_detailRow(context.tr('التاريخ', 'Date')")
text1 = text1.replace("const Text('إغلاق')", "Text(context.tr('إغلاق', 'Close'))")
text1 = text1.replace("Text(_getActionText(status))", "Text(_getActionText(status, context))")
text1 = text1.replace("String _getActionText(TripStatus status)", "String _getActionText(TripStatus status, BuildContext context)")
text1 = text1.replace("text: 'السجل',", "text: context.tr('السجل', 'History'),")
text1 = text1.replace("const Text('السجل')", "Text(context.tr('السجل', 'History'))")

with open(path1, 'w', encoding='utf-8') as f:
    f.write(text1)


# fix driver map
path2 = 'd:/satthaapp3/satthaapp3/lib/features/driver/screens/driver_map_screen.dart'
with open(path2, 'r', encoding='utf-8') as f:
    text2 = f.read()

text2 = text2.replace("import 'package:flutter_riverpod/flutter_riverpod.dart';", "import 'package:flutter_riverpod/flutter_riverpod.dart';\nimport '../../../core/utils/extensions.dart';")
text2 = text2.replace("'أنت الآن متصل وتتلقى الطلبات'", "context.tr('أنت الآن متصل وتتلقى الطلبات', 'You are online and receiving requests')")
text2 = text2.replace("'أنت غير متصل'", "context.tr('أنت غير متصل', 'You are offline')")
text2 = text2.replace("const Text('غير متصل')", "Text(context.tr('غير متصل', 'Offline'))")
text2 = text2.replace("'متصل'", "context.tr('متصل', 'Online')")
text2 = text2.replace("'إيقاف الاتصال'", "context.tr('إيقاف الاتصال', 'Go Offline')")
text2 = text2.replace("'بدء الاتصال'", "context.tr('بدء الاتصال', 'Go Online')")
text2 = text2.replace("'ستتوقف عن تلقي الطلبات الجديدة'", "context.tr('ستتوقف عن تلقي الطلبات الجديدة', 'You will stop receiving new requests')")
text2 = text2.replace("'ستبدأ في تلقي الطلبات الجديدة'", "context.tr('ستبدأ في تلقي الطلبات الجديدة', 'You will start receiving new requests')")
text2 = text2.replace("const Text('إغلاق')", "Text(context.tr('إغلاق', 'Close'))")

with open(path2, 'w', encoding='utf-8') as f:
    f.write(text2)

