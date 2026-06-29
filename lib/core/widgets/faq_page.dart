import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// صفحة الأسئلة الشائعة - FAQ Page
class FAQPage extends StatefulWidget {
  const FAQPage({super.key});

  @override
  State<FAQPage> createState() => _FAQPageState();
}

class _FAQPageState extends State<FAQPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  int _expandedIndex = -1;

  static const List<_FAQCategory> _categories = [
    _FAQCategory(
      title: 'عام',
      icon: Icons.help_outline,
      color: Color(0xFF2979FF),
      questions: [
        _FAQItem(
          question: 'ما هو تطبيق ديسكافري؟',
          answer:
              'ديسكافري هو تطبيق لخدمات السطحات والإنقاذ على الطريق في الإمارات. يمكنك طلب سطحة لنقل سيارتك بسهولة وسرعة مع تتبع مباشر وأسعار واضحة.',
        ),
        _FAQItem(
          question: 'كيف أطلب سطحة؟',
          answer:
              '1. افتح التطبيق وحدد موقعك\n'
              '2. اختر نوع مركبتك\n'
              '3. حدد الوجهة على الخريطة\n'
              '4. اختر السائق المناسب من القائمة\n'
              '5. أكمل عملية الدفع\n'
              '6. تتبع السائق مباشرة على الخريطة',
        ),
        _FAQItem(
          question: 'ما هي المناطق المغطاة بالخدمة؟',
          answer:
              'حالياً نغطي جميع مناطق أبوظبي والمناطق المحيطة بها. نعمل على التوسع لتغطية باقي الإمارات قريباً.',
        ),
        _FAQItem(
          question: 'هل الخدمة متاحة على مدار الساعة؟',
          answer:
              'نعم! خدماتنا متاحة 24 ساعة في اليوم، 7 أيام في الأسبوع. يمكنك طلب سطحة في أي وقت.',
        ),
      ],
    ),
    _FAQCategory(
      title: 'الأسعار والدفع',
      icon: Icons.payment,
      color: Color(0xFF4CAF50),
      questions: [
        _FAQItem(
          question: 'كيف يتم تحديد السعر؟',
          answer:
              'يتم تحديد السعر تلقائياً بناءً على:\n'
              '• المسافة بين موقع الاستلام والوجهة\n'
              '• نوع المركبة التي تحتاج نقلها\n'
              '• أسعار تبدأ من 100 درهم كحد أدنى\n'
              'السعر يظهر لك بشكل واضح قبل تأكيد الطلب.',
        ),
        _FAQItem(
          question: 'ما هي طرق الدفع المتاحة؟',
          answer:
              'حالياً يمكنك الدفع عبر المحفظة الإلكترونية داخل التطبيق. رصيد المحفظة يُضاف تلقائياً عند إلغاء رحلة مدفوعة.',
        ),
        _FAQItem(
          question: 'كيف أسترجع رصيد المحفظة؟',
          answer:
              'يمكنك طلب استرجاع الرصيد إلى حسابك البنكي من خلال:\n'
              '1. اذهب إلى "حسابي"\n'
              '2. اضغط على "استرجاع الرصيد"\n'
              '3. أدخل تفاصيل حسابك البنكي (IBAN)\n'
              '4. حدد المبلغ المراد استرجاعه\n'
              'سيتم معالجة الطلب خلال 3-5 أيام عمل.',
        ),
        _FAQItem(
          question: 'هل يمكنني إلغاء الطلب بعد الدفع؟',
          answer:
              'نعم، يمكنك إلغاء الطلب وسيتم إرجاع المبلغ كاملاً إلى محفظتك الإلكترونية داخل التطبيق.',
        ),
      ],
    ),
    _FAQCategory(
      title: 'الرحلات والتتبع',
      icon: Icons.local_shipping,
      color: Color(0xFFFF8F00),
      questions: [
        _FAQItem(
          question: 'هل يمكنني تتبع السطحة مباشرة؟',
          answer:
              'نعم! بعد تأكيد الطلب والدفع، يمكنك تتبع موقع السائق على الخريطة في الوقت الفعلي. ستتلقى أيضاً إشعارات عند كل تحديث في حالة الرحلة.',
        ),
        _FAQItem(
          question: 'ما هي مراحل الرحلة؟',
          answer:
              '1. ⏳ في انتظار القبول - السائق يراجع طلبك\n'
              '2. ✅ تم القبول - سائق قبل الطلب\n'
              '3. 💳 تم الدفع - بانتظار وصول السائق\n'
              '4. 🚛 في الطريق - السائق متجه لموقعك\n'
              '5. 📍 وصل السائق - السائق في موقعك\n'
              '6. ⬆️ تم الرفع - سيارتك على السطحة\n'
              '7. 🚗 في الطريق للوجهة - نقل لموقع التسليم\n'
              '8. 📍 وصل الوجهة - السائق وصل\n'
              '9. ⬇️ تم الإنزال - سيارتك نزلت\n'
              '10. ✅ مكتملة - الرحلة انتهت',
        ),
        _FAQItem(
          question: 'ماذا أفعل إذا تأخر السائق؟',
          answer:
              'إذا تأخر السائق أكثر من المتوقع، يمكنك:\n'
              '• الاتصال بالسائق مباشرة من شاشة التتبع\n'
              '• التواصل مع الدعم الفني\n'
              '• إلغاء الطلب واسترجاع المبلغ',
        ),
      ],
    ),
    _FAQCategory(
      title: 'الحساب والأمان',
      icon: Icons.security,
      color: Color(0xFF9C27B0),
      questions: [
        _FAQItem(
          question: 'كيف أعدّل معلوماتي الشخصية؟',
          answer:
              'اذهب إلى "حسابي" ← اضغط على بطاقة البروفايل (فيها أيقونة التعديل) ← عدّل الاسم أو رقم الهاتف ← اضغط "حفظ التغييرات".',
        ),
        _FAQItem(
          question: 'كيف أحذف حسابي؟',
          answer:
              'لحذف حسابك نهائياً:\n'
              '1. اذهب إلى "حسابي"\n'
              '2. اضغط على بطاقة البروفايل\n'
              '3. انتقل لأسفل واضغط "حذف الحساب"\n'
              '4. أكد عملية الحذف\n\n'
              '⚠️ تحذير: هذا الإجراء لا يمكن التراجع عنه وسيحذف جميع بياناتك.',
        ),
        _FAQItem(
          question: 'هل بياناتي آمنة؟',
          answer:
              'نعم، نحن نأخذ خصوصية بياناتك بجدية. نستخدم تشفيراً متقدماً لحماية معلوماتك الشخصية ومعلومات الدفع. يمكنك قراءة سياسة الخصوصية الكاملة من صفحة الحساب.',
        ),
      ],
    ),
    _FAQCategory(
      title: 'الدعم الفني',
      icon: Icons.support_agent,
      color: Color(0xFFE53935),
      questions: [
        _FAQItem(
          question: 'كيف أتواصل مع الدعم الفني؟',
          answer:
              'يمكنك التواصل معنا عبر:\n'
              '• مركز الدعم في التطبيق (حسابي ← الدعم الفني)\n'
              '• واتساب من صفحة الحساب\n'
              'فريقنا متاح للمساعدة على مدار الساعة.',
        ),
        _FAQItem(
          question: 'كيف أقدم شكوى؟',
          answer:
              '1. اذهب إلى "حسابي"\n'
              '2. اضغط على "مركز الدعم الفني والشكاوى"\n'
              '3. اضغط على "+" لإنشاء تذكرة جديدة\n'
              '4. اختر نوع المشكلة واكتب التفاصيل\n'
              'سيتم الرد عليك في أقرب وقت.',
        ),
      ],
    ),
  ];

  List<_FAQCategory> get _filteredCategories {
    if (_searchQuery.isEmpty) return _categories;

    return _categories
        .map((cat) {
          final filteredQuestions = cat.questions
              .where(
                (q) =>
                    q.question.contains(_searchQuery) ||
                    q.answer.contains(_searchQuery),
              )
              .toList();
          if (filteredQuestions.isEmpty) return null;
          return _FAQCategory(
            title: cat.title,
            icon: cat.icon,
            color: cat.color,
            questions: filteredQuestions,
          );
        })
        .whereType<_FAQCategory>()
        .toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = _filteredCategories;
    int globalIndex = 0;

    return Scaffold(
      appBar: AppBar(title: const Text('الأسئلة الشائعة')),
      body: Column(
        children: [
          // شريط البحث
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'ابحث عن سؤالك...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // محتوى الأسئلة
          Expanded(
            child: categories.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: AppTheme.textMuted,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'لم يتم العثور على نتائج',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'جرب كلمات بحث مختلفة',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: categories.length,
                    itemBuilder: (context, catIndex) {
                      final category = categories[catIndex];
                      final startIndex = globalIndex;
                      globalIndex += category.questions.length;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // عنوان الفئة
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: category.color.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    category.icon,
                                    color: category.color,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  category.title,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: category.color.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${category.questions.length}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: category.color,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // الأسئلة
                          ...category.questions.asMap().entries.map((entry) {
                            final qIndex = startIndex + entry.key;
                            final question = entry.value;
                            final isExpanded = _expandedIndex == qIndex;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: isExpanded
                                      ? category.color.withValues(alpha: 0.3)
                                      : Colors.transparent,
                                ),
                              ),
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    _expandedIndex = isExpanded ? -1 : qIndex;
                                  });
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              question.question,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                                color: isExpanded
                                                    ? category.color
                                                    : null,
                                              ),
                                            ),
                                          ),
                                          AnimatedRotation(
                                            turns: isExpanded ? 0.5 : 0,
                                            duration: const Duration(
                                              milliseconds: 200,
                                            ),
                                            child: Icon(
                                              Icons.keyboard_arrow_down,
                                              color: isExpanded
                                                  ? category.color
                                                  : AppTheme.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                      AnimatedCrossFade(
                                        firstChild: const SizedBox.shrink(),
                                        secondChild: Padding(
                                          padding: const EdgeInsets.only(
                                            top: 12,
                                          ),
                                          child: Text(
                                            question.answer,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: AppTheme.textSecondary,
                                              height: 1.7,
                                            ),
                                          ),
                                        ),
                                        crossFadeState: isExpanded
                                            ? CrossFadeState.showSecond
                                            : CrossFadeState.showFirst,
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),

                          if (catIndex < categories.length - 1)
                            const SizedBox(height: 8),
                        ],
                      );
                    },
                  ),
          ),

          // زر التواصل أسفل الصفحة
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: AppTheme.cardBorder, width: 1),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.chat_bubble_outline,
                  color: AppTheme.primaryBlue,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'لم تجد إجابة لسؤالك؟',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'تواصل مع فريق الدعم الفني',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('الدعم الفني'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FAQCategory {
  final String title;
  final IconData icon;
  final Color color;
  final List<_FAQItem> questions;

  const _FAQCategory({
    required this.title,
    required this.icon,
    required this.color,
    required this.questions,
  });
}

class _FAQItem {
  final String question;
  final String answer;

  const _FAQItem({required this.question, required this.answer});
}
