// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// English keys are stable UI messages; interpolated values use named placeholders.
/// Administrator-authored content is displayed verbatim unless a translation exists.
class AppStrings {
  const AppStrings(this.locale);
  final Locale locale;
  bool get arabic => locale.languageCode == 'ar';
  String number(Object value) {
    final text = value.toString();
    if (!arabic) return text;
    return text.replaceAllMapped(
      RegExp('[0-9]'),
      (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)],
    );
  }

  String text(String key, [Map<String, Object> args = const {}]) {
    var value = arabic ? arabicMessages[key] ?? key : key;
    for (final entry in args.entries) {
      value = value.replaceAll(
        '{${entry.key}}',
        entry.value is num ? number(entry.value) : entry.value.toString(),
      );
    }
    return value;
  }

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings) ??
      AppStrings(Localizations.maybeLocaleOf(context) ?? const Locale('en'));
  static const delegate = _StringsDelegate();
}

extension DramaMeiStrings on BuildContext {
  AppStrings get strings => AppStrings.of(this);
  String t(String key, [Map<String, Object> args = const {}]) =>
      strings.text(key, args);
  String n(Object value) => strings.number(value);
}

class _StringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _StringsDelegate();
  @override
  bool isSupported(Locale locale) => ['en', 'ar'].contains(locale.languageCode);
  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture(AppStrings(locale));
  @override
  bool shouldReload(_StringsDelegate old) => false;
}

/// Const-friendly localized label for existing widgets and disabled legacy views.
class LText extends StatelessWidget {
  const LText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.semanticsLabel,
  });
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final String? semanticsLabel;
  @override
  Widget build(BuildContext context) => Text(
        context.t(data),
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        softWrap: softWrap,
        semanticsLabel:
            semanticsLabel == null ? null : context.t(semanticsLabel!),
      );
}

const arabicMessages = <String, String>{
  'Daily check-in renews each day. Other tasks are claimed once.': 'تتجدد مكافأة الحضور كل يوم. باقي المهام تُستلم مرة واحدة.',
  'Check in once per day. Resets at platform midnight.': 'سجّل حضورك مرة يوميًا. تتجدد المكافأة عند منتصف الليل بتوقيت المنصة.',
  'Verify your email address, then claim your Coins.': 'أكّد بريدك الإلكتروني ثم استلم العملات.',
  'Add {count} published dramas to My List, then claim.': 'أضف {count} من المسلسلات المنشورة إلى قائمتي ثم استلم المكافأة.',
  'Complete the task conditions, then claim your Coins.': 'أكمل شروط المهمة ثم استلم العملات.',
  'Complete the conditions to unlock this reward.': 'أكمل الشروط لتصبح المكافأة متاحة.',
  'This task is no longer available. Refresh your rewards.': 'هذه المهمة لم تعد متاحة. حدّث صفحة المكافآت.',
  'Task unavailable': 'المهمة غير متاحة',
  'Task reward': 'مكافأة مهمة',
  'Continue as guest': 'المتابعة كضيف',
  'Forgot password': 'نسيت كلمة المرور',
  'If the account exists, a secure reset link will be emailed.': 'إذا كان الحساب موجودًا، سيُرسل رابط آمن لإعادة تعيين كلمة المرور.',
  'Account security': 'أمان الحساب',
  'Change your password to continue.': 'غيّر كلمة المرور للمتابعة.',
  'Current password': 'كلمة المرور الحالية',
  'New password': 'كلمة المرور الجديدة',
  'Confirm password': 'تأكيد كلمة المرور',
  'Change password': 'تغيير كلمة المرور',
  'Verify email': 'تأكيد البريد الإلكتروني',
  'Verification link sent.': 'تم إرسال رابط التأكيد.',
  'Coins are added only after server verification.': 'تضاف العملات بعد تحقق الخادم فقط.',
  'Rewarded advertisements are currently disabled.': 'إعلانات المكافآت معطّلة حاليًا.',
  'Each eligible task can be claimed once.': 'يمكن استلام مكافأة كل مهمة مؤهلة مرة واحدة.',
  'No eligible tasks are enabled.': 'لا توجد مهام مكافآت مفعّلة.',
  'Reward verified': 'تم تأكيد المكافأة',
  'Verification pending. Refresh your wallet later.': 'التحقق قيد الانتظار. حدّث المحفظة لاحقًا.',
  'Claim reward': 'استلام المكافأة',
  'Claimed': 'تم الاستلام',
  'Valid until {date}': 'ساري حتى {date}',
  'month': 'شهر',
  'All paid episodes while your subscription is valid.': 'كل الحلقات المدفوعة أثناء صلاحية الاشتراك.',
  'Payments are not configured. No charges or activation are possible.': 'الدفع غير مُعد. لا يمكن التحصيل أو تفعيل الاشتراك.',
  'Sign in to subscribe': 'سجّل الدخول للاشتراك',
  'Sign in to unlock paid episodes': 'سجّل الدخول لفتح الحلقات المدفوعة',
  'Free episodes are available to guests.': 'الحلقات المجانية متاحة للضيوف.',
  'Rewards are currently unavailable.': 'المكافآت غير متاحة حاليًا.',
  'The reward limit has been reached. Try again later.': 'تم الوصول إلى حد المكافآت. حاول لاحقًا.',
  'Task conditions are not fulfilled.': 'لم تتحقق شروط المهمة.',
  'Your active VIP already permits playback. No Coins were charged.': 'اشتراك VIP الساري يسمح بالمشاهدة. لم تُخصم عملات.',
  'No ad is available right now.': 'لا يوجد إعلان متاح حاليًا.',
  'Watch ad': 'مشاهدة إعلان',
  'Free trailer · No Coins required': 'لقطة مجانية · لا تحتاج عملات',
  'Back': 'رجوع',
  'Pause': 'إيقاف مؤقت',
  'Play': 'تشغيل',
  'Fit video': 'احتواء الفيديو',
  'Fill screen': 'ملء الشاشة',
  'Continue Watching': 'متابعة المشاهدة',
  'Resume EP.{number} at {seconds}s':
      'استئناف الحلقة {number} عند {seconds} ثانية',
  'Continue in episode order': 'تابع الحلقات بالترتيب',
  'Unlock EP.{number} first. No Coins have been deducted.':
      'افتح الحلقة {number} أولاً. لم يتم خصم أي عملات.',
  'Go to prerequisite': 'اذهب إلى الحلقة المطلوبة',
  'Unlock earlier paid episodes in this series first.':
      'افتح الحلقات المدفوعة السابقة في هذا المسلسل أولاً.',
  'Promotional Reels': 'لقطات ترويجية',
  'No trailers published yet.': 'لا توجد لقطات ترويجية منشورة بعد.',
  'Watch Series': 'شاهد المسلسل',
  'Go to rewards': 'عرض المكافآت',
  'Earn bonus': 'احصل على مكافآت',
  '{cost} Bonus Coins - Your balance: {balance}':
      '{cost} عملات مكافآت - رصيدك: {balance}',
  'SHORT VIDEOS. INFINITE DISCOVERY.': 'قصص قصيرة. آفاق لا تنتهي.',
  'Cannot restore the local API session. Check the server.':
      'تعذّر استعادة الجلسة. تحقّق من اتصال الخدمة وحاول مجددًا.',
  'Retry': 'إعادة المحاولة',
  'Your profile, My List, and viewing activity will be permanently deleted. Your transaction history is retained for fraud prevention and financial recordkeeping.':
      'سيُحذف حسابك وقائمتك وسجل مشاهدتك نهائيًا. يُحتفظ بسجل المعاملات لمنع الاحتيال ولأغراض السجلات المالية.',
  'Search loaded stories': 'ابحث في القصص المحمّلة',
  'Sign in to earn bonus': 'سجّل الدخول للحصول على المكافآت',
  'Account & Subscription': 'الحساب والاشتراك',
  'Ad-free, 1080p, exclusive VIP series.':
      'دون إعلانات، بجودة 1080p، مع مسلسلات حصرية للمشتركين.',
  'Browse categories, then sign in when you are ready to watch.':
      'تصفّح التصنيفات، ثم سجّل الدخول لبدء المشاهدة.',
  'Check back soon for fresh short dramas.':
      'عد قريبًا لاكتشاف مسلسلات قصيرة جديدة.',
  'Create account or sign in': 'إنشاء حساب أو تسجيل الدخول',
  'DEMO ONLY: sharing is disabled for fictional local content.':
      'وضع تجريبي: مشاركة المحتوى المحلي الخيالي غير مفعّلة.',
  'Delete account': 'حذف الحساب',
  'Delete your DramaMei account?': 'هل تريد حذف حسابك في دراما مي؟',
  'Info': 'التفاصيل',
  'No offerings available right now.': 'لا توجد عروض متاحة حاليًا.',
  'No previews yet': 'لا توجد عروض تجريبية بعد',
  'No shorts yet': 'لا توجد لقطات بعد',
  'Preview DramaMei': 'استكشف دراما مي',
  'Read More': 'عرض المزيد',
  'Restore purchases': 'استعادة المشتريات',
  'Short dramas before you sign up': 'اكتشف المسلسلات القصيرة قبل التسجيل',
  'Subscribe to VIP': 'اشترك في العضوية المميزة',
  'Subscriptions and purchases are disabled in local demo.':
      'الاشتراكات والمشتريات غير مفعّلة في الوضع التجريبي.',
  'Tap to retry': 'اضغط للمحاولة مجددًا',
  'Upgrade to watch this short.': 'هذه اللقطة تتطلب عضوية مميزة.',
  'VIP Membership': 'العضوية المميزة',
  'VIP episode': 'حلقة للمشتركين',
  'Video delivery is not configured. Open an episode from Discover to check access.':
      'خدمة الفيديو غير مجهّزة بعد. افتح حلقة من صفحة الاكتشاف للتحقق من إتاحتها.',
  'DramaMei': 'دراما مي',
  'About DramaMei': 'عن دراما مي',
  'Ownership': 'الملكية',
  'Project owner': 'مالك المشروع',
  'Contact': 'التواصل',
  'Licensing': 'الترخيص',
  'Copyright © 2026 DramaMei. All rights reserved.':
      'حقوق النشر © ٢٠٢٦ دراما مي. جميع الحقوق محفوظة.',
  'First-party application code is proprietary. Third-party components retain their own licenses.':
      'كود التطبيق مملوك للمشروع. المكونات الخارجية تحتفظ بتراخيصها الخاصة.',
  'Short Dramas, Big Emotions': 'دراما قصيرة، مشاعر كبيرة',
  'Watch {title} on DramaMei': 'شاهد {title} على دراما مي',
  'Open-source licenses': 'تراخيص المصادر المفتوحة',
  'Discover': 'اكتشف',
  'Home': 'الرئيسية',
  'Shorts': 'لقطات',
  'Rewards': 'المكافآت',
  'My List': 'قائمتي',
  'Profile': 'حسابي',
  'Settings': 'الإعدادات',
  'Wallet': 'المحفظة',
  'Watch history': 'سجل المشاهدة',
  'Demo watch history': 'سجل المشاهدة التجريبي',
  'For You': 'لك',
  'New': 'الجديد',
  'Hot': 'الأكثر رواجًا',
  'Adventure': 'مغامرات',
  'Scary': 'غموض ورعب',
  'Anime': 'أنمي',
  'VIP': 'VIP',
  'All': 'الكل',
  'Categories': 'التصنيفات',
  'Stories worth staying for.': 'حكايات تستحق وقتك.',
  'Your next story starts here.': 'حكايتك القادمة تبدأ هنا.',
  'Handpicked stories': 'حكايات مختارة',
  'Explore the collection': 'اكتشف المجموعة',
  'Continue watching': 'تابع المشاهدة',
  'Search': 'بحث',
  'Search stories': 'ابحث عن حكاية',
  'Search by title': 'ابحث باسم المسلسل',
  'Clear search': 'مسح البحث',
  'No matching stories': 'لا توجد حكايات مطابقة',
  'Try another title or category.': 'جرّب اسمًا أو تصنيفًا آخر.',
  'No published series yet.': 'لا توجد مسلسلات منشورة بعد.',
  'No stories in this category.': 'لا توجد حكايات في هذا التصنيف.',
  'Load more': 'عرض المزيد',
  'Refresh catalog': 'تحديث المسلسلات',
  '{count} EP': '{count} حلقات',
  'EP.{number}': 'الحلقة {number}',
  '{count}s': '{count} ث',
  'Episodes': 'الحلقات',
  'Episode player': 'مشغّل الحلقات',
  'Series not found': 'المسلسل غير متاح',
  'About this story': 'عن الحكاية',
  'Read more': 'اقرأ المزيد',
  'Read less': 'عرض أقل',
  'Watch now': 'شاهد الآن',
  'Start watching': 'ابدأ المشاهدة',
  'Free': 'مجانية',
  'Unlocked': 'مفتوحة',
  'Locked': 'مقفلة',
  'Save': 'حفظ',
  'Saved': 'محفوظ',
  'Details': 'التفاصيل',
  'Previous': 'السابقة',
  'Next': 'التالية',
  'Choose an episode': 'اختر حلقة',
  'No episodes yet': 'لا توجد حلقات بعد',
  'Episodes will appear when published.': 'ستظهر الحلقات عند نشرها.',
  'Paid Coins': 'عملات مدفوعة',
  'Bonus Coins': 'عملات إضافية',
  'Bonus': 'إضافية',
  'Coins': 'عملات',
  'Demo Coins': 'عملات تجريبية',
  'Total balance': 'الرصيد الإجمالي',
  'Your balance': 'رصيدك',
  '{count} Coins': '{count} عملة',
  '{count} Demo Coins': '{count} عملة تجريبية',
  'My account': 'حسابي',
  'Registered viewer': 'مشاهد مسجّل',
  'Demo Guest': 'ضيف تجريبي',
  'Demo only': 'وضع تجريبي',
  'Server wallet and episode entitlements': 'محفظة وصلاحيات محفوظة في حسابك',
  'Local wallet': 'محفظة تجريبية محلية',
  'Transaction history': 'سجل المعاملات',
  'No transactions yet': 'لا توجد معاملات بعد',
  'Your wallet activity will appear here.': 'ستظهر معاملات محفظتك هنا.',
  'Episode unlocked': 'فتح حلقة',
  'Development fixture credit': 'رصيد للاختبار المحلي',
  'Wallet transaction': 'معاملة محفظة',
  'Demo starting Coins': 'الرصيد التجريبي الأولي',
  'Demo daily check-in': 'تسجيل الحضور التجريبي',
  'Simulated reward': 'مكافأة محاكاة',
  'Refund': 'استرداد',
  'Purchase': 'شراء',
  'Rewarded ad': 'إعلان بمكافأة',
  'Daily check-in': 'تسجيل الحضور اليومي',
  'After: {paid} Paid / {bonus} Bonus':
      'بعد المعاملة: {paid} مدفوعة / {bonus} إضافية',
  '{paid} Paid / {bonus} Bonus': '{paid} مدفوعة / {bonus} إضافية',
  'Refresh wallet and profile': 'تحديث المحفظة والحساب',
  'Earn Rewards': 'احصل على مكافآت',
  'Explore demo rewards': 'جرّب المكافآت',
  'Wallet & Coins': 'المحفظة والعملات',
  'View favorites': 'عرض المحفوظات',
  'Account preferences': 'تفضيلات الحساب',
  'Manage your experience': 'خصص تجربتك',
  'Sign out': 'تسجيل الخروج',
  'Back to Discover': 'العودة إلى اكتشف',
  'Sign in to view profile': 'سجّل الدخول لعرض حسابك',
  'Sign in to save series': 'سجّل الدخول لحفظ المسلسلات',
  'Your saved series will stay synced on this device.':
      'ستبقى مسلسلاتك المحفوظة متزامنة على هذا الجهاز.',
  'No saved series yet': 'لم تحفظ أي مسلسل بعد',
  'Save a series and it will appear here.': 'احفظ مسلسلًا ليظهر هنا.',
  'Play a free or unlocked episode to begin.':
      'شاهد حلقة مجانية أو مفتوحة لتبدأ.',
  'Language': 'اللغة',
  'Appearance': 'المظهر',
  'Device language': 'لغة الجهاز',
  'English': 'English',
  'Arabic': 'العربية',
  'Dark': 'داكن',
  'Light': 'فاتح',
  'System': 'حسب الجهاز',
  'Choose your language': 'اختر لغتك',
  'Make DramaMei yours.': 'دراما مي على ذوقك.',
  'Changes apply immediately.': 'تُطبّق التغييرات فورًا.',
  'Preferences could not be saved. Try again.':
      'تعذّر حفظ التفضيلات. حاول مرة أخرى.',
  'Privacy & playback': 'الخصوصية والمشاهدة',
  'No account data is stored in appearance preferences.':
      'تفضيلات المظهر لا تحتوي على بيانات حسابك.',
  'No real ads or purchases.': 'لا توجد إعلانات أو عمليات شراء حقيقية.',
  'Local demo · no real money': 'تجربة محلية · بلا أموال حقيقية',
  'Sign in': 'تسجيل الدخول',
  'Create account': 'إنشاء حساب',
  'Create a new account': 'إنشاء حساب جديد',
  'I have an account': 'لديّ حساب',
  'Name': 'الاسم',
  'Email': 'البريد الإلكتروني',
  'Password': 'كلمة المرور',
  'Welcome back': 'أهلًا بعودتك',
  'A world of stories awaits.': 'عالم من الحكايات بانتظارك.',
  'Your story starts with DramaMei.': 'حكايتك تبدأ مع دراما مي.',
  'Continue as Demo Guest': 'المتابعة كضيف تجريبي',
  'Continue with Google': 'المتابعة باستخدام Google',
  'Use 12+ characters, upper/lower case, a number and a symbol.':
      'استخدم ١٢ حرفًا على الأقل، مع أحرف كبيرة وصغيرة ورقم ورمز.',
  'Show password': 'إظهار كلمة المرور',
  'Hide password': 'إخفاء كلمة المرور',
  'Unlock this episode': 'افتح هذه الحلقة',
  'Unlock episode': 'فتح الحلقة',
  'Confirm unlock': 'تأكيد فتح الحلقة',
  'Confirm': 'تأكيد',
  'Cancel': 'إلغاء',
  'Unlocking…': 'جارٍ فتح الحلقة…',
  'Refresh price and wallet': 'تحديث السعر والمحفظة',
  'Bonus Coins are used first.': 'تُستخدم العملات الإضافية أولًا.',
  'This episode accepts Paid Coins only.':
      'هذه الحلقة تقبل العملات المدفوعة فقط.',
  'Insufficient eligible Coins. Rewards and purchases are disabled.':
      'الرصيد المتاح غير كافٍ. المكافآت والشراء غير مفعّلين.',
  'Unlock for {cost} Coins? Paid: {paid}, Bonus: {bonus}. The current price and eligible balance are checked when you confirm.':
      'هل تريد فتح الحلقة مقابل {cost} عملة؟ رصيدك: {paid} مدفوعة و{bonus} إضافية. يُراجع السعر والرصيد المتاح عند التأكيد.',
  '{cost} Coins — Paid: {paid}, Bonus: {bonus}':
      '{cost} عملة — مدفوعة: {paid}، إضافية: {bonus}',
  'Earn Demo Coins': 'احصل على عملات تجريبية',
  '{cost} Demo Coins - Your balance: {balance}':
      '{cost} عملة تجريبية - رصيدك: {balance}',
  'This episode is VIP-only': 'هذه الحلقة للمشتركين فقط',
  'Get VIP': 'العضوية',
  'Coin & Rewards': 'العملات والمكافآت',
  'Make time for your next story.': 'خذ وقتك مع حكايتك القادمة.',
  'Daily check-in system': 'الحضور اليومي',
  'Daily reward': 'المكافأة اليومية',
  '+5 Demo Coins - 20-hour cooldown': '+٥ عملات تجريبية - متاحة كل ٢٠ ساعة',
  'Claim': 'استلام',
  'Claimed today': 'تم الاستلام اليوم',
  'Claim today’s demo reward': 'استلم مكافأتك التجريبية',
  'Task rewards': 'مكافآت المهام',
  'DEMO ONLY: simulated reward': 'وضع تجريبي: مكافأة محاكاة',
  '+12 Demo Coins - no ad is requested': '+١٢ عملة تجريبية - دون طلب إعلان',
  'Simulate': 'محاكاة',
  'Demo Coins: {balance}': 'عملات تجريبية: {balance}',
  'DEMO ONLY - Coins have no monetary value. No real advertisements or purchases.':
      'وضع تجريبي فقط - العملات بلا قيمة مالية. لا توجد إعلانات أو عمليات شراء حقيقية.',
  'Locked demo episodes cost 30 Demo Coins. Profile shows the local transaction history.':
      'تحتاج الحلقة التجريبية المقفلة إلى ٣٠ عملة تجريبية. تجد سجل المعاملات المحلي في حسابك.',
  'Already claimed today. Come back later.':
      'استلمت المكافأة بالفعل. عُد لاحقًا.',
  'Sign in required.': 'يجب تسجيل الدخول.',
  'Rewards, advertising and purchases are disabled in LOCAL_API.':
      'المكافآت والإعلانات والشراء غير مفعّلة في الاتصال المحلي.',
  'Not available yet': 'غير متاح حاليًا',
  'Ad rewards': 'مكافآت الإعلانات',
  'Purchases & membership': 'الشراء والعضوية',
  'Unavailable in this environment': 'غير مفعّل في هذه البيئة',
  'No active subscription': 'لا يوجد اشتراك مفعّل',
  'Real rewards require verified server approval.':
      'المكافآت الحقيقية تحتاج إلى اعتماد موثّق من الخادم.',
  'Membership': 'العضوية',
  'Subscriptions': 'الاشتراكات',
  'Subscriptions and purchases are disabled in LOCAL_API.':
      'الاشتراكات والشراء غير مفعّلين في الاتصال المحلي.',
  'DEMO ONLY': 'وضع تجريبي فقط',
  'Loading…': 'جارٍ التحميل…',
  'Try again': 'حاول مجددًا',
  'Something went wrong': 'حدث خطأ',
  'We hit an unexpected error. Pull to refresh or try again.':
      'حدث خطأ غير متوقع. اسحب للتحديث أو حاول مرة أخرى.',
  'No connection': 'لا يوجد اتصال',
  'Check your internet and try again.': 'تحقق من اتصالك ثم حاول مرة أخرى.',
  'That took too long': 'استغرق الطلب وقتًا طويلًا',
  'Try again in a moment.': 'حاول مرة أخرى بعد قليل.',
  'Media not configured': 'الفيديو غير متاح بعد',
  'API request unavailable': 'تعذّر إكمال الطلب',
  'Video delivery is not configured in this development environment.':
      'خدمة الفيديو لم تُجهّز بعد في هذه البيئة المحلية.',
  'Unlock this episode before playback.': 'افتح هذه الحلقة قبل مشاهدتها.',
  'Not enough eligible Coins. Refresh your wallet and try again.':
      'العملات المتاحة غير كافية. حدّث محفظتك وحاول مجددًا.',
  'Sign in again or check your email and password.':
      'سجّل الدخول مجددًا أو تحقق من البريد الإلكتروني وكلمة المرور.',
  'This account is disabled.': 'هذا الحساب معطّل.',
  'Check the form. Registration requires a name and a 12-character password with mixed case, a number and a symbol.':
      'راجع البيانات. يتطلب التسجيل اسمًا وكلمة مرور من ١٢ حرفًا، تشمل أحرفًا كبيرة وصغيرة ورقمًا ورمزًا.',
  'This content is unavailable or unpublished.':
      'هذا المحتوى غير متاح أو لم يُنشر بعد.',
  'Too many requests. Wait before trying again.':
      'طلبات كثيرة. انتظر قليلًا ثم حاول مجددًا.',
  'The request timed out. Retry; an unlock retry uses the same key.':
      'انتهت مهلة الطلب. حاول مجددًا؛ لن تُخصم العملات مرتين لنفس طلب الفتح.',
  'Cannot reach the local API. Check the server and emulator connection.':
      'تعذّر الاتصال بالخدمة المحلية. تحقق من الخادم واتصال المحاكي.',
  'Request cancelled.': 'أُلغي الطلب.',
  'This feature is not supported by the current API.':
      'هذه الميزة غير متاحة في الخدمة الحالية.',
  'The API request failed. Refresh and try again.':
      'تعذّر إكمال الطلب. حدّث الصفحة وحاول مجددًا.',
  'Protected playback': 'مشاهدة محمية',
  'No video is substituted for unavailable media.':
      'لن يُستبدل الفيديو غير المتاح بمحتوى آخر.',
  // Original fictional bundled catalog, not translations of arbitrary server content.
  'The Last Lantern': 'الفانوس الأخير',
  'The Thirteenth Hour': 'الساعة الثالثة عشرة',
  'Letters from Tomorrow': 'رسائل من الغد',
  'A young cartographer follows a light across a city that changes every night.':
      'تتبع رسّامة خرائط شابة ضوءًا غامضًا في مدينة تتبدّل كل ليلة.',
  'Two siblings discover a clock that gives their quiet town one extra hour.':
      'يكتشف شقيقان ساعة تمنح بلدتهما الهادئة ساعة إضافية.',
  'An apprentice inventor receives five letters from her future self.':
      'تتلقى مخترعة متدرّبة خمس رسائل من نفسها في المستقبل.',
  'A Light in the Fog': 'ضوء في الضباب',
  'The Moving Map': 'الخريطة المتحرّكة',
  'Beyond the Bridge': 'ما وراء الجسر',
  'The Keeper': 'الحارس',
  'A New Dawn': 'فجر جديد',
  'The Silent Clock': 'الساعة الصامتة',
  'A Missing Minute': 'الدقيقة المفقودة',
  'The Hidden Hour': 'الساعة الخفية',
  'The Decision': 'القرار',
  'Time Returns': 'عودة الزمن',
  'The First Letter': 'الرسالة الأولى',
  'An Unlikely Friend': 'صديق غير متوقّع',
  'The Workshop': 'الورشة',
  'A Different Future': 'مستقبل مختلف',
  'The Final Letter': 'الرسالة الأخيرة',
  'App version': 'إصدار التطبيق',
  'Support': 'الدعم',
  'DramaMei Support': 'دعم دراما مي',
  'Contact details are currently unavailable.':
      'بيانات التواصل غير متاحة حاليًا.',
  'Legal information': 'المعلومات القانونية',
};
