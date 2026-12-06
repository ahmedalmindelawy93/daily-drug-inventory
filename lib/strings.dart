/// All user-facing Arabic strings in one place.
abstract final class Strings {
  static const String appTitle = 'جرد الأدوية اليومي';

  static const String addDrug = 'إضافة دواء';
  static const String editDrug = 'تعديل الدواء';
  static const String drugName = 'اسم الدواء';
  static const String unit = 'الوحدة';
  static const String quantity = 'الكمية';
  static const String minQuantity = 'الحد الأدنى';
  static const String setQuantity = 'تحديد الكمية';
  static const String increase = 'زيادة';
  static const String decrease = 'نقصان';

  static const String save = 'حفظ';
  static const String cancel = 'إلغاء';
  static const String edit = 'تعديل';
  static const String delete = 'حذف';
  static const String retry = 'إعادة المحاولة';

  static const String deleteTitle = 'حذف الدواء';
  static String deleteConfirm(String name) =>
      'هل تريد حذف "$name" وكل سجلاته؟';

  static const String noDrugs = 'لا توجد أدوية بعد. اضغط "إضافة دواء" للبدء.';
  static const String lowStock = 'الكمية منخفضة';

  static const String requiredField = 'هذا الحقل مطلوب';
  static const String invalidNumber = 'أدخل رقمًا صحيحًا (0 أو أكبر)';
  static const String duplicateDrug = 'يوجد دواء بهذا الاسم مسبقًا';
  static const String operationFailed = 'تعذّر تنفيذ العملية';
  static const String loadFailed = 'تعذّر تحميل البيانات';

  static const String dailyReport = 'التقرير اليومي';
  static const String reportDate = 'التاريخ';
  static const String changeDate = 'تغيير التاريخ';
  static const String closingStock = 'الرصيد';
  static const String dayChange = 'حركة اليوم';
  static const String movementsTitle = 'حركات اليوم';
  static const String noMovements = 'لا توجد حركات في هذا اليوم';
  static const String noDrugsForDate = 'لا توجد أدوية مسجّلة في هذا التاريخ';
  static const String totalDrugs = 'عدد الأدوية';
  static const String lowStockCount = 'أدوية منخفضة';
  static const String time = 'الوقت';
  static const String afterMovement = 'بعد الحركة';

  static const String exportPdf = 'تصدير PDF';
  static const String exportPng = 'تصدير PNG';
  static const String exportFailed = 'تعذّر التصدير';
}
