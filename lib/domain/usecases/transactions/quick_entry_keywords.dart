/// Everyday words that point to a built-in category, already folded with
/// `foldText`. Words with two common meanings (ميه: a bottle or the bill)
/// are left out: a missing guess costs one tap, a wrong one a wrong report.
const quickEntryKeywords = <String, List<String>>{
  'expense_food_drink': [
    'اكل', 'فطار', 'غدا', 'غداء', 'عشا', 'عشاء', 'سوبرماركت', //
    'سوبر ماركت', 'ماركت', 'بقاله', 'خضار', 'فاكهه', 'لحمه', 'فراخ',
    'عيش', 'لبن', 'جبنه', 'بيض', 'سمك', 'food', 'groceries', 'grocery',
    'supermarket', 'breakfast', 'lunch', 'dinner', 'bread', 'milk',
    'meat', 'vegetables', 'fruit',
  ],
  'expense_cafes_restaurants': [
    'قهوه', 'شاي', 'كافيه', 'نسكافيه', 'عصير', 'مطعم', 'بيتزا', //
    'برجر', 'كشري', 'شاورما', 'دليفري', 'طلبات', 'coffee', 'tea',
    'cafe', 'restaurant', 'pizza', 'burger', 'delivery', 'talabat',
  ],
  'expense_transport': [
    'مواصلات', 'مترو', 'اوبر', 'كريم', 'تاكسي', 'توكتوك', //
    'ميكروباص', 'اتوبيس', 'قطر', 'بنزين', 'سولار', 'ركنه', 'جراج',
    'uber', 'careem', 'indrive', 'didi', 'taxi', 'metro', 'bus', 'train',
    'fuel', 'petrol', 'parking',
  ],
  'expense_clothing': [
    'هدوم', 'لبس', 'ملابس', 'جزمه', 'كوتشي', 'قميص', 'بنطلون', //
    'فستان', 'طرحه', 'clothes', 'shoes', 'shirt',
  ],
  'expense_healthcare': [
    'دكتور', 'دوا', 'دواء', 'ادويه', 'صيدليه', 'علاج', 'تحاليل', //
    'اشعه', 'مستشفي', 'كشف', 'doctor', 'pharmacy', 'medicine',
    'hospital', 'dentist',
  ],
  'expense_household': [
    'كهربا', 'كهرباء', 'مياه', 'غاز', 'ايجار', 'صيانه', 'سباك', //
    'كهربائي', 'منظفات', 'بواب', 'rent', 'electricity', 'water', 'gas',
    'cleaning', 'maintenance',
  ],
  'expense_personal_care': [
    'حلاق', 'حلاقه', 'كوافير', 'برفان', 'haircut', 'barber', 'salon', //
  ],
  'expense_subscriptions': [
    'نت', 'انترنت', 'اشتراك', 'باقه', 'رصيد', 'نتفليكس', 'شاهد', //
    'internet', 'subscription', 'netflix', 'shahid', 'spotify',
    'youtube', 'anghami',
  ],
  'expense_entertainment': [
    'سينما', 'خروجه', 'فسحه', 'نادي', 'العاب', 'سفر', 'رحله', //
    'مصيف', 'cinema', 'movie', 'trip', 'club', 'game', 'games', 'outing',
  ],
  'income_salary': ['مرتب', 'راتب', 'قبض', 'salary', 'payroll'],
  'income_freelance': ['فريلانس', 'عميل', 'freelance', 'client'],
};
