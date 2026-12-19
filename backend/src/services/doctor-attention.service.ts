import { config } from '@alias/config'
import { calendarDateKeyInTimeZone } from '@alias/utils/dateOnly'

// Clinical date-only values are stored at UTC midnight, not as local instants.
const dayKey = (value: Date | string): string | null => {
  const d = value instanceof Date ? value : new Date(value)
  return Number.isFinite(d.getTime()) ? d.toISOString().slice(0, 10) : null
}
const timestamp = (value: Date | string | number) =>
  value instanceof Date ? value.getTime() : new Date(value).getTime()
const weekdays = ['sunday', 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday']

function buildTakenDoseSet(patient: any): Set<string> {
  const taken = new Set<string>()
  for (const d of patient.medical_config?.taken_doses ?? []) {
    const key = dayKey(d)
    if (key) taken.add(key)
  }
  return taken
}

export function doseRecordForDay(patient: any, date: string, today: string, takenSet?: Set<string>) {
  const start = patient.medical_config?.therapy_start_date
  const startKey = start ? dayKey(start) : null
  const amount = Number(patient.weekly_dosage?.[weekdays[new Date(`${date}T00:00:00Z`).getUTCDay()]!] ?? 0)
  const taken = takenSet
    ? takenSet.has(date)
    : (patient.medical_config?.taken_doses ?? []).some((d: Date | string) => dayKey(d) === date)
  const state = taken ? 'taken'
    : !startKey ? 'unknown'
    : date < startKey || amount <= 0 ? 'not_scheduled'
    : date > today ? 'upcoming'
    : date === today ? 'pending' : 'not_recorded'
  return { date, amount, state }
}

export function buildDoseHistory(patient: any, now = new Date(), historyStart?: Date | string) {
  const today = calendarDateKeyInTimeZone(now, config.dosageReminderTimezone)
  const [year, month] = today.split('-').map(Number) as [number, number, number]
  let start = new Date(Date.UTC(year, month - 3, 1))
  if (historyStart) {
    const therapyStart = new Date(historyStart)
    if (Number.isFinite(therapyStart.getTime()) && therapyStart < start) {
      start = new Date(Date.UTC(therapyStart.getUTCFullYear(), therapyStart.getUTCMonth(), 1))
    }
  }
  const end = new Date(Date.UTC(year, month, 0))
  const takenSet = buildTakenDoseSet(patient)
  const days = []
  for (const cursor = new Date(start); cursor <= end; cursor.setUTCDate(cursor.getUTCDate() + 1)) {
    const cursorKey = dayKey(cursor)
    if (cursorKey) {
      days.push(doseRecordForDay(patient, cursorKey, today, takenSet))
    }
  }
  return { today, timezone: config.dosageReminderTimezone, current_schedule_only: true, days }
}

// Use one clinical day for the Mongo projection and every row, including
// requests that cross midnight while loading a large roster.
export function attentionWindow(now: Date) {
  const today = calendarDateKeyInTimeZone(now, config.dosageReminderTimezone)
  const end = new Date(today + 'T00:00:00Z')
  const start = new Date(end)
  start.setUTCDate(start.getUTCDate() - config.missedDoseEscalationWindowDays)
  const cutoff = new Date(end)
  cutoff.setUTCDate(cutoff.getUTCDate() - config.inrReminderIntervalDays)
  const days = []
  for (const date = new Date(start); date < end; date.setUTCDate(date.getUTCDate() + 1)) {
    days.push(date.toISOString().slice(0, 10))
  }
  return { today, start, end, days, cutoffKey: dayKey(cutoff) }
}

/** Explainable workflow ordering only. No INR-based clinical urgency. */
export function buildDoctorAttention(patient: any, now = new Date(), window = attentionWindow(now)) {
  const { today, cutoffKey } = window
  const history = patient.inr_history ?? []
  let latest
  let pending = 0
  let unknown = 0
  let waitingSince
  // Latest test (then upload time) and oldest pending upload are independent.
  for (const report of history) {
    if (!latest || (timestamp(report.test_date) - timestamp(latest.test_date) ||
      timestamp(report.uploaded_at ?? 0) - timestamp(latest.uploaded_at ?? 0)) > 0) {
      latest = report
    }
    if (!report.review_status) unknown++
    if (report.review_status === 'pending') {
      pending++
      const since = report.uploaded_at ?? report.test_date
      if (waitingSince == null || timestamp(since) < timestamp(waitingSince)) waitingSince = since
    }
  }
  const target = patient.medical_config?.target_inr
  const validTarget = Number.isFinite(target?.min) && Number.isFinite(target?.max) && target.min < target.max
  const outside = latest && validTarget ? latest.inr_value < target.min || latest.inr_value > target.max : null
  const review = patient.medical_config?.next_review_date ? dayKey(patient.medical_config.next_review_date) : null
  const lastTest = latest?.test_date ?? patient.medical_config?.therapy_start_date
  const lastTestKey = lastTest ? dayKey(lastTest) : null
  const takenSet = buildTakenDoseSet(patient)
  let recordingGaps = 0
  for (const date of window.days) {
    if (doseRecordForDay(patient, date, today, takenSet).state === 'not_recorded') recordingGaps++
  }
  const reasons: string[] = []
  if (pending) reasons.push('reports_pending')
  if (review && review < today) reasons.push('review_overdue')
  else if (review === today) reasons.push('review_today')
  if (lastTestKey && cutoffKey && lastTestKey <= cutoffKey) reasons.push('inr_monitoring_gap')
  if (recordingGaps >= config.missedDoseEscalationThreshold) reasons.push('dose_recording_gap')
  if (!history.length) reasons.push('no_inr')
  if (unknown) reasons.push('review_unknown')
  return {
    reasons,
    priority: pending ? 0 : review && review <= today ? 1 : reasons.length ? 2 : 3,
    pending_reports: pending,
    unknown_review_reports: unknown,
    waiting_since: waitingSince ?? null,
    latest_inr: latest ? { value: latest.inr_value, test_date: latest.test_date } : null,
    target_min: validTarget ? target.min : null,
    target_max: validTarget ? target.max : null,
    outside_target: outside,
    next_review_date: review,
    recording_gaps: recordingGaps,
    recording_window_days: config.missedDoseEscalationWindowDays,
    calculated_at: now.toISOString(),
  }
}
