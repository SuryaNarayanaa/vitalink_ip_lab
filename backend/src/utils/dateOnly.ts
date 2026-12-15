/** Parse a date-only DD-MM-YYYY or YYYY-MM-DD value without locale ambiguity. */
export function parseStrictDateOnly(value: string): Date | undefined {
  const match = value.match(/^(?:(\d{2})-(\d{2})-(\d{4})|(\d{4})-(\d{2})-(\d{2}))$/)
  if (!match) return undefined
  const day = Number(match[1] ?? match[6])
  const month = Number(match[2] ?? match[5])
  const year = Number(match[3] ?? match[4])
  // Persist date-only clinical values at UTC midnight so application instances
  // with different host timezones store the same instant for the same day.
  // Avoid Date.UTC year remapping for years 0–99 by constructing with a neutral
  // year and then applying setUTCFullYear with the requested year.
  const date = new Date(Date.UTC(2000, month - 1, day))
  date.setUTCFullYear(year)
  return date.getUTCFullYear() === year && date.getUTCMonth() === month - 1 && date.getUTCDate() === day
    ? date
    : undefined
}

/** Return the sortable YYYY-MM-DD key encoded by a validated date-only value. */
export function dateOnlyStringKey(value: string): string | undefined {
  const match = value.match(/^(?:(\d{2})-(\d{2})-(\d{4})|(\d{4})-(\d{2})-(\d{2}))$/)
  if (!match || !parseStrictDateOnly(value)) return undefined
  const day = match[1] ?? match[6]
  const month = match[2] ?? match[5]
  const year = match[3] ?? match[4]
  return `${year}-${month}-${day}`
}

/** Format an instant as a sortable calendar-date key in an explicit timezone. */
export function calendarDateKeyInTimeZone(date: Date, timeZone: string): string {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(date)
  const part = (type: Intl.DateTimeFormatPartTypes) =>
    parts.find(item => item.type === type)?.value ?? ''
  return `${part('year')}-${part('month')}-${part('day')}`
}

/** Normalize an instant to UTC midnight (00:00:00.000Z) of its UTC calendar date. */
export function toUtcMidnight(date: Date): Date {
  return new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate()))
}

/** Return UTC midnight of the day following the given UTC calendar date. */
export function nextUtcDay(date: Date): Date {
  return new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate() + 1))
}

/** Format a UTC calendar date as sortable YYYY-MM-DD. */
export function utcDateOnlyKey(date: Date): string {
  const yyyy = date.getUTCFullYear()
  const mm = String(date.getUTCMonth() + 1).padStart(2, '0')
  const dd = String(date.getUTCDate()).padStart(2, '0')
  return `${yyyy}-${mm}-${dd}`
}

/** Parse a YYYY-MM-DD date-only key into a UTC midnight Date. */
export function utcDateFromKey(key: string): Date {
  const [year, month, day] = key.split('-').map(Number)
  return new Date(Date.UTC(year, month - 1, day))
}

/** Format a UTC calendar date as DD-MM-YYYY. */
export function formatDDMMYYYY(date: Date): string {
  const dd = String(date.getUTCDate()).padStart(2, '0')
  const mm = String(date.getUTCMonth() + 1).padStart(2, '0')
  const yyyy = date.getUTCFullYear()
  return `${dd}-${mm}-${yyyy}`
}

/**
 * Subtract calendar months from a UTC date while clamping the day-of-month
 * to the target month's last day (preventing e.g. Mar 31 - 1 month -> Mar 3).
 */
export function subtractUtcMonthsClamped(date: Date, months: number): Date {
  const year = date.getUTCFullYear()
  const month = date.getUTCMonth()
  const day = date.getUTCDate()
  const targetMonthIndex = month - months
  const lastDayOfTargetMonth = new Date(Date.UTC(year, targetMonthIndex + 1, 0)).getUTCDate()
  return new Date(Date.UTC(year, targetMonthIndex, Math.min(day, lastDayOfTargetMonth)))
}
