// Arabic labels + a visual tone for every enum value the database uses.

export type Tone = 'green' | 'amber' | 'red' | 'blue' | 'violet' | 'gray' | 'teal';

type Dict = Record<string, [string, Tone]>;

export const LABELS: Record<string, Dict> = {
  role: {
    donor: ['متبرع', 'teal'], beneficiary: ['مستفيد', 'blue'], pharmacist: ['صيدلي', 'green'],
    doctor: ['طبيب', 'violet'], charity: ['جمعية', 'amber'], admin: ['مدير', 'red'],
  },
  account_status: {
    active: ['مفعّل', 'green'], pending: ['بانتظار المراجعة', 'amber'], suspended: ['موقوف', 'red'], rejected: ['مرفوض', 'gray'],
  },
  facility_type: { pharmacy: ['صيدلية', 'green'], charity: ['جمعية خيرية', 'amber'] },
  facility_status: {
    pending: ['بانتظار المراجعة', 'amber'], approved: ['معتمدة', 'green'], suspended: ['موقوفة', 'red'], rejected: ['مرفوضة', 'gray'],
  },
  donation_status: {
    submitted: ['مُرسل', 'blue'], under_review: ['قيد المراجعة', 'amber'], accepted: ['مقبول', 'teal'],
    received: ['تم الاستلام', 'violet'], available: ['متاح', 'green'], dispensed: ['تم صرفه', 'green'],
    rejected: ['مرفوض', 'red'], withdrawn: ['سحبه المتبرع', 'gray'], withdrawn_by_facility: ['سحبته المنشأة', 'gray'],
  },
  request_status: {
    submitted: ['مُرسل', 'blue'], under_review: ['قيد المراجعة', 'amber'], needs_info: ['يحتاج معلومات', 'amber'],
    medical_review: ['مراجعة طبية', 'violet'], pharmacy_review: ['مراجعة الصيدلية', 'teal'], approved: ['موافق عليه', 'green'],
    fulfilled: ['تم الصرف', 'green'], rejected: ['مرفوض', 'red'], appealed: ['تظلّم', 'violet'], cancelled: ['ملغي', 'gray'],
  },
  report_status: { open: ['مفتوح', 'red'], investigating: ['قيد التحقيق', 'amber'], resolved: ['تم الحل', 'green'], dismissed: ['مرفوض', 'gray'] },
  report_target: {
    medicine: ['دواء', 'teal'], facility: ['منشأة', 'green'], request: ['طلب', 'blue'], donation: ['تبرع', 'amber'],
    user: ['مستخدم', 'violet'], app: ['التطبيق', 'gray'],
  },
  feedback_status: { open: ['جديدة', 'red'], in_progress: ['قيد المعالجة', 'amber'], closed: ['مغلقة', 'green'] },
  feedback_kind: { complaint: ['شكوى', 'red'], suggestion: ['اقتراح', 'blue'] },
  ban_request_status: { pending: ['بانتظار القرار', 'amber'], approved: ['تمت الموافقة', 'red'], rejected: ['مرفوض', 'gray'] },
  campaign_status: { pending: ['بانتظار الموافقة', 'amber'], active: ['شغّالة', 'green'], ended: ['انتهت', 'gray'], rejected: ['مرفوضة', 'red'] },
  audit_target: {
    request: ['طلب', 'blue'], donation: ['تبرع', 'amber'], user: ['مستخدم', 'violet'], professional: ['ترخيص مهني', 'violet'],
    facility: ['منشأة', 'green'], report: ['بلاغ', 'red'], settings: ['إعدادات', 'gray'], catalog: ['كتالوج', 'teal'],
    content: ['محتوى', 'teal'], ban: ['حظر', 'red'], broadcast: ['إشعار جماعي', 'blue'],
    campaign: ['حملة تبرع', 'amber'],
    // action prefixes that are not audit_target values
    stock: ['مخزون', 'teal'], document: ['مستند طبي', 'gray'],
  },
  page_slug: {
    about_us: ['من نحن', 'gray'], about_app: ['عن التطبيق', 'gray'], privacy: ['سياسة الخصوصية', 'gray'],
    security: ['الأمان', 'gray'], terms: ['الشروط والأحكام', 'gray'], medical: ['إخلاء المسؤولية الطبية', 'gray'],
    transparency: ['الشفافية: كيف نعمل', 'gray'], donation_policy: ['سياسة التبرع بالأدوية', 'gray'],
    team: ['فريقنا', 'gray'],
  },
};

export const label = (group: string, v?: string | null) => (v ? LABELS[group]?.[v]?.[0] ?? v : '—');
export const tone = (group: string, v?: string | null): Tone => (v ? LABELS[group]?.[v]?.[1] ?? 'gray' : 'gray');
export const options = (group: string) => Object.entries(LABELS[group]).map(([value, [text]]) => ({ value, text }));

/** Human text for audit actions such as "request.rejected". */
export function actionText(action: string): string {
  const [target, verb] = action.split('.');
  const verbs: Record<string, string> = {
    created: 'إنشاء', updated: 'تعديل', rejected: 'رفض', approved: 'موافقة', submitted: 'إرسال', fulfilled: 'صرف',
    under_review: 'بدء مراجعة', needs_info: 'طلب معلومات', medical_review: 'إحالة طبية', pharmacy_review: 'إحالة للصيدلية',
    appealed: 'تظلّم', cancelled: 'إلغاء', accepted: 'قبول', received: 'استلام', available: 'إتاحة', dispensed: 'صرف',
    withdrawn: 'سحب', withdrawn_by_facility: 'سحب من المنشأة', assigned: 'إسناد', verified: 'توثيق', unverified: 'إلغاء توثيق',
    role_changed: 'تغيير دور', status_changed: 'تغيير حالة', banned: 'حظر', unbanned: 'رفع حظر', deleted: 'حذف', resolved: 'حل',
    saved: 'حفظ', replied: 'رد', settings: 'إعدادات', update: 'تعديل', app: 'تعديل إعدادات التطبيق', logo: 'تغيير الشعار',
    logo_removed: 'إزالة الشعار', sent: 'إرسال', active: 'نشر', ended: 'إنهاء', expiry_jobs: 'تنبيهات الصلاحية', contact: 'تعديل بيانات التواصل', page: 'تعديل صفحة', help: 'تعديل محتوى', delete: 'حذف',
    reserve: 'حجز كمية', release: 'إلغاء حجز', view: 'اطلاع', super_admin_on: 'منح صلاحية المدير الرئيسي',
    super_admin_off: 'إزالة صلاحية المدير الرئيسي', ban: 'حظر', assign: 'إسناد', deletion_requested: 'طلب حذف الحساب',
  };
  const t = LABELS.audit_target[target]?.[0];
  const v = verbs[verb ?? ''];
  return t && v ? `${v} · ${t}` : action;
}
