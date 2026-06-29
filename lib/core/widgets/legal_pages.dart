import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// صفحة الشروط والأحكام
class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الشروط والأحكام')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSection(
              'مقدمة',
              'مرحباً بك في تطبيق ديسكافري لخدمات السطحة والمساعدة على الطريق. '
                  'باستخدامك لهذا التطبيق، فإنك توافق على الالتزام بهذه الشروط والأحكام. '
                  'يرجى قراءتها بعناية قبل استخدام خدماتنا.',
            ),
            _buildSection(
              '1. تعريف الخدمة',
              'ديسكافري هو تطبيق إلكتروني يربط بين العملاء ومقدمي خدمات السطحة والمساعدة على الطريق. '
                  'يتيح التطبيق للعملاء طلب خدمة نقل المركبات والحصول على المساعدة في حالات الطوارئ.',
            ),
            _buildSection(
              '2. شروط الاستخدام',
              '• يجب أن يكون عمرك 18 عاماً أو أكثر لاستخدام التطبيق.\n'
                  '• يجب تقديم معلومات صحيحة ودقيقة عند التسجيل.\n'
                  '• أنت مسؤول عن الحفاظ على سرية حسابك وكلمة المرور.\n'
                  '• يحظر استخدام التطبيق لأي أغراض غير قانونية.\n'
                  '• يحق لنا تعليق أو إنهاء حسابك في حالة مخالفة هذه الشروط.',
            ),
            _buildSection(
              '3. الأسعار والدفع',
              '• يتم تحديد أسعار الخدمات بناءً على المسافة ونوع المركبة.\n'
                  '• يجب دفع قيمة الخدمة قبل بدء الرحلة.\n'
                  '• يتم الدفع عبر المحفظة الإلكترونية في التطبيق.\n'
                  '• في حالة إلغاء الرحلة، قد يتم استرداد المبلغ حسب سياسة الإلغاء.',
            ),
            _buildSection(
              '4. سياسة الإلغاء',
              '• يمكن إلغاء الطلب قبل وصول السائق دون أي رسوم.\n'
                  '• بعد تأكيد رفع المركبة، لا يمكن إلغاء الرحلة.\n'
                  '• في حالة الإلغاء بعد الدفع وقبل رفع المركبة، يتم استرداد المبلغ بالكامل.',
            ),
            _buildSection(
              '5. المسؤولية',
              '• شركة ديسكافري تعمل كوسيط بين العملاء ومقدمي الخدمة.\n'
                  '• نحن لا نتحمل مسؤولية أي أضرار تحدث أثناء نقل المركبة إلا في حالات الإهمال المثبت.\n'
                  '• يتحمل العميل مسؤولية التأكد من حالة مركبته قبل وبعد النقل.\n'
                  '• يلتزم السائق بالتعامل بحرص مع المركبات المنقولة.',
            ),
            _buildSection(
              '6. التقييم والشكاوى',
              '• يمكن للعملاء تقييم الخدمة بعد كل رحلة.\n'
                  '• يمكن تقديم شكوى عبر نظام تذاكر الدعم في التطبيق.\n'
                  '• نلتزم بمراجعة جميع الشكاوى والرد عليها خلال 48 ساعة.',
            ),
            _buildSection(
              '7. التعديلات',
              'نحتفظ بالحق في تعديل هذه الشروط في أي وقت. '
                  'سيتم إخطارك بأي تغييرات جوهرية عبر التطبيق. '
                  'استمرارك في استخدام التطبيق بعد التعديل يعتبر موافقة على الشروط الجديدة.',
            ),
            const SizedBox(height: 20),
            Center(
              child: Text(
                'آخر تحديث: مارس 2026',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(content, style: const TextStyle(fontSize: 14, height: 1.8)),
        ],
      ),
    );
  }
}

/// صفحة سياسة الخصوصية
class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سياسة الخصوصية')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSection(
              'مقدمة',
              'نحن في ديسكافري نقدر خصوصيتك ونلتزم بحماية بياناتك الشخصية. '
                  'توضح هذه السياسة كيفية جمع واستخدام وحماية معلوماتك عند استخدام تطبيقنا.',
            ),
            _buildSection(
              '1. البيانات التي نجمعها',
              '• معلومات الحساب: الاسم، البريد الإلكتروني، رقم الهاتف.\n'
                  '• بيانات الموقع: موقعك الجغرافي لتحديد نقاط الاستلام والتسليم.\n'
                  '• بيانات المركبة: رقم اللوحة ونوع المركبة (للعملاء).\n'
                  '• بيانات الرحلات: سجل الرحلات والتقييمات والمدفوعات.\n'
                  '• معلومات الجهاز: نوع الجهاز ونظام التشغيل لتحسين الخدمة.',
            ),
            _buildSection(
              '2. كيف نستخدم بياناتك',
              '• تقديم خدمات السطحة وربطك بأقرب سائق متاح.\n'
                  '• معالجة المدفوعات وإدارة المحفظة الإلكترونية.\n'
                  '• إرسال إشعارات حول حالة رحلتك.\n'
                  '• تحسين جودة الخدمة وتجربة المستخدم.\n'
                  '• التواصل معك بخصوص الدعم الفني والشكاوى.',
            ),
            _buildSection(
              '3. مشاركة البيانات',
              '• نشارك موقعك مع السائق المخصص لرحلتك فقط أثناء الرحلة.\n'
                  '• لا نبيع بياناتك الشخصية لأي طرف ثالث.\n'
                  '• قد نشارك البيانات مع الجهات القانونية عند الطلب الرسمي.\n'
                  '• نستخدم خدمات سحابية آمنة لتخزين البيانات.',
            ),
            _buildSection(
              '4. حماية البيانات',
              '• نستخدم تشفير SSL/TLS لحماية البيانات أثناء النقل.\n'
                  '• نخزن البيانات في خوادم آمنة مع نسخ احتياطية.\n'
                  '• نطبق مبدأ الحد الأدنى من البيانات - نجمع فقط ما نحتاجه.\n'
                  '• نجري مراجعات أمنية دورية لأنظمتنا.',
            ),
            _buildSection(
              '5. حقوقك',
              '• الوصول إلى بياناتك الشخصية وطلب نسخة منها.\n'
                  '• تصحيح أي بيانات غير دقيقة.\n'
                  '• طلب حذف حسابك وبياناتك.\n'
                  '• الانسحاب من الإشعارات التسويقية.\n'
                  '• تقديم شكوى للجهات المختصة بحماية البيانات.',
            ),
            _buildSection(
              '6. ملفات تعريف الارتباط',
              'لا يستخدم التطبيق ملفات تعريف الارتباط (Cookies). '
                  'نستخدم التخزين المحلي فقط لحفظ إعدادات التطبيق وحالة تسجيل الدخول.',
            ),
            _buildSection(
              '7. التحديثات',
              'قد نقوم بتحديث سياسة الخصوصية هذه من حين لآخر. '
                  'سنقوم بإعلامك بأي تغييرات جوهرية عبر التطبيق.',
            ),
            _buildSection(
              '8. التواصل',
              'إذا كانت لديك أي أسئلة حول سياسة الخصوصية هذه، '
                  'يمكنك التواصل معنا عبر نظام تذاكر الدعم في التطبيق.',
            ),
            const SizedBox(height: 20),
            Center(
              child: Text(
                'آخر تحديث: مارس 2026',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(content, style: const TextStyle(fontSize: 14, height: 1.8)),
        ],
      ),
    );
  }
}

/// دالة مساعدة لفتح صفحات الشروط والخصوصية
void openTermsOfService(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const TermsOfServicePage()));
}

void openPrivacyPolicy(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()));
}
