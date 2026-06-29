import os
path = 'd:/satthaapp3/satthaapp3/lib/features/driver/screens/driver_orders_screen.dart'
with open(path, 'r', encoding='utf-8') as f:
    text = f.read()

text = text.replace("'أرباحي'", "context.tr('أرباحي', 'My Earnings')")
text = text.replace("const Text(\n                                    context.tr('أرباحي', 'My Earnings')", "Text(\n                                    context.tr('أرباحي', 'My Earnings')")
text = text.replace("'إجمالي الأرباح'", "context.tr('إجمالي الأرباح', 'Total Earnings')")
text = text.replace("'${totalEarnings.toStringAsFixed(0)} درهم'", "'${totalEarnings.toStringAsFixed(0)} ${context.tr('درهم', 'AED')}'")

text = text.replace("const TextStyle(\n                                              color: Colors.white,\n                                              fontSize: 36,\n                                              fontWeight: FontWeight.bold,\n                                            )", "TextStyle(\n                                              color: Colors.white,\n                                              fontSize: 36,\n                                              fontWeight: FontWeight.bold,\n                                            )")

with open(path, 'w', encoding='utf-8') as f:
    f.write(text)
