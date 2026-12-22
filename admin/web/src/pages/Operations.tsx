import type { ComponentType } from 'react';
import { Link } from 'react-router-dom';
import { motion } from 'framer-motion';
import {
  Radar, ClipboardList, HeartHandshake, Truck, Stethoscope, Hourglass, Scale, Unlink, PackageX, ShieldAlert,
  CalendarClock, Building2, BadgeCheck, MessageSquareText, Flag, Ban, UserX, BellOff, RefreshCw, CheckCircle2,
} from 'lucide-react';
import { useApi } from '../lib/hooks';
import { ago, fmtNum } from '../lib/format';
import { Card, Empty, ErrorBox, PageHeader, Skeleton } from '../components/ui';

type Item = { id: string; title: string; at: string };
type Ops = { queues: Record<string, { count: number; items: Item[] }>; generated_at: string };
type Tone = 'red' | 'amber' | 'blue' | 'green' | 'violet' | 'teal' | 'gray';
type Queue = {
  key: string; title: string; hint: string; icon: ComponentType<{ size?: number }>; tone: Tone;
  item: (id: string) => string; all: string;
};

// Every queue returned by admin_operations_center(), grouped by who acts next.
const GROUPS: { title: string; queues: Queue[] }[] = [
  {
    title: 'الطلبات',
    queues: [
      { key: 'new_requests', title: 'طلبات جديدة', hint: 'لم تبدأ مراجعتها بعد', icon: ClipboardList, tone: 'blue', item: (id) => '/requests/' + id, all: '/requests?status=submitted' },
      { key: 'risk_requests', title: 'طلبات عليها مؤشر خطر', hint: 'روشتة مكررة أو استخدام متكرر', icon: ShieldAlert, tone: 'red', item: (id) => '/requests/' + id, all: '/requests?risk=1' },
      { key: 'doctor_unassigned', title: 'تحتاج إسناد طبيب', hint: 'في المراجعة الطبية بدون طبيب', icon: Stethoscope, tone: 'violet', item: (id) => '/requests/' + id, all: '/requests?status=medical_review' },
      { key: 'medical_waiting', title: 'مراجعة طبية متأخرة', hint: 'عند الطبيب منذ أكثر من 48 ساعة', icon: Hourglass, tone: 'amber', item: (id) => '/requests/' + id, all: '/requests?status=medical_review' },
      { key: 'appeals', title: 'تظلّمات', hint: 'بانتظار قرار المدير', icon: Scale, tone: 'violet', item: (id) => '/requests/' + id, all: '/requests?status=appealed' },
    ],
  },
  {
    title: 'المخزون والتسليم',
    queues: [
      { key: 'unmatched', title: 'طلبات بلا حجز مخزون', hint: 'معتمدة أو عند الصيدلية ولم يُحجز لها دواء', icon: Unlink, tone: 'amber', item: (id) => '/requests/' + id, all: '/requests?status=approved' },
      { key: 'late_handovers', title: 'تسليمات متأخرة', hint: 'موافق عليها منذ أكثر من 7 أيام', icon: Truck, tone: 'red', item: (id) => '/requests/' + id, all: '/requests?status=approved' },
      { key: 'donations_review', title: 'تبرعات تنتظر المراجعة', hint: 'مرسلة أو قيد المراجعة', icon: HeartHandshake, tone: 'blue', item: (id) => '/donations/' + id, all: '/donations?pending=1' },
      { key: 'donations_dropoff', title: 'تبرعات مقبولة لم تُسلَّم', hint: 'بانتظار وصولها للصيدلية', icon: PackageX, tone: 'teal', item: (id) => '/donations/' + id, all: '/donations?status=accepted' },
      { key: 'expiring_stock', title: 'مخزون قريب الانتهاء', hint: 'متاح وينتهي خلال 3 أشهر', icon: CalendarClock, tone: 'amber', item: (id) => '/donations/' + id, all: '/catalog' },
    ],
  },
  {
    title: 'الحسابات والجهات',
    queues: [
      { key: 'pending_facilities', title: 'منشآت تنتظر الاعتماد', hint: 'صيدليات وجمعيات', icon: Building2, tone: 'amber', item: () => '/facilities', all: '/facilities' },
      { key: 'pending_professionals', title: 'تراخيص مهنية للمراجعة', hint: 'أطباء وصيادلة وجمعيات', icon: BadgeCheck, tone: 'violet', item: (id) => '/users/' + id, all: '/users?status=pending' },
      { key: 'deletion_requests', title: 'طلبات حذف حساب', hint: 'تُنفّذ من Supabase بعد الإيقاف', icon: UserX, tone: 'gray', item: (id) => '/users/' + id, all: '/users?deletion=1' },
    ],
  },
  {
    title: 'الإشراف والنظام',
    queues: [
      { key: 'open_feedback', title: 'شكاوى واقتراحات مفتوحة', hint: 'لم تُغلق بعد', icon: MessageSquareText, tone: 'blue', item: () => '/feedback', all: '/feedback' },
      { key: 'open_reports', title: 'بلاغات مفتوحة', hint: 'مفتوحة أو قيد التحقيق', icon: Flag, tone: 'red', item: () => '/reports', all: '/reports' },
      { key: 'ban_requests', title: 'طلبات حظر', hint: 'من الأطباء والصيادلة', icon: Ban, tone: 'red', item: () => '/bans', all: '/bans' },
      { key: 'push_failures', title: 'إشعارات لم تصل للهاتف', hint: 'آخر 24 ساعة؛ راجع Edge Function send-push', icon: BellOff, tone: 'gray', item: () => '/audit', all: '/settings' },
    ],
  },
];

export default function Operations() {
  const { data, error, loading, refreshing, reload } = useApi<Ops>('/operations-center');
  const total = data ? Object.values(data.queues).reduce((s, q) => s + q.count, 0) : 0;

  return (
    <>
      <PageHeader
        title="مركز العمليات"
        subtitle={data ? (total ? `${fmtNum(total)} عنصرًا ينتظر قرارًا أو متابعة · تحديث ${ago(data.generated_at)}` : 'لا شيء ينتظر الآن') : 'كل ما ينتظر قرارًا في مكان واحد'}
        icon={<Radar size={22} />}
        actions={<button className="icon-btn" onClick={reload} aria-label="تحديث" title="تحديث"><RefreshCw size={18} className={refreshing ? 'spin' : ''} /></button>}
      />
      {error && <ErrorBox text={error} />}
      {GROUPS.map((g, gi) => (
        <section key={g.title} aria-labelledby={'ops-' + gi}>
          <h3 id={'ops-' + gi} className="sub-title">{g.title}</h3>
          <div className="grid-3">
            {g.queues.map((q, i) => {
              const v = data?.queues[q.key];
              const n = v?.count ?? 0;
              const Icon = q.icon;
              return (
                <Card key={q.key} delay={(gi * 5 + i) * 0.03}
                  title={q.title}
                  icon={<span className={'q-icon t-' + (n ? q.tone : 'green')}><Icon size={16} /></span>}
                  actions={loading ? <Skeleton w={28} h={22} /> : <b className={'ops-count' + (n ? '' : ' zero')} aria-label={`العدد ${n}`}>{fmtNum(n)}</b>}>
                  <p className="muted ops-hint">{q.hint}</p>
                  {loading ? <Skeleton h={34} /> : n === 0 ? (
                    <p className="ops-clear"><CheckCircle2 size={15} /> لا يوجد</p>
                  ) : (
                    <>
                      <ul className="queue">
                        {v!.items.map((it, k) => (
                          <motion.li key={it.id} initial={{ opacity: 0, x: -8 }} animate={{ opacity: 1, x: 0 }} transition={{ delay: k * 0.04 }}>
                            <Link to={q.item(it.id)}>
                              <div><b>{it.title}</b></div>
                              <time className="muted">{ago(it.at)}</time>
                            </Link>
                          </motion.li>
                        ))}
                      </ul>
                      {n > v!.items.length && <Link className="link-more" to={q.all}>عرض الكل ({fmtNum(n)})</Link>}
                    </>
                  )}
                </Card>
              );
            })}
          </div>
        </section>
      ))}
      {data && total === 0 && <Empty text="كل الطوابير فارغة 🎉" />}
    </>
  );
}
