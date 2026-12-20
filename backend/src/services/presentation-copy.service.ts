import translations from '@alias/config/localized-copy.json'
import { requestLanguage } from '@alias/constants/localization'
import mongoose from 'mongoose'
import AppProperties from '@alias/models/appproperties.model'
import { PROPERTY_DEFAULTS } from '@alias/services/app-properties.service'

/** Snapshot per operation. Configuration failure must not stop clinical work. */
export function translateTemplate(language: string | undefined, key: string, fallback: string) {
  const locale = requestLanguage(language)
  if (locale === 'en') return fallback
  const catalogue: Record<string, string> = translations[locale as keyof typeof translations]
  return Object.hasOwn(catalogue, key) ? catalogue[key]! : fallback
}

export function formatLocalizedTemplate(
  language: string | undefined,
  template: string,
  arguments_: Record<string, unknown> = {},
) {
  const value = translateTemplate(language, template, template)
  // One pass prevents placeholder-like user data from becoming a template.
  return value.replace(/\{([a-zA-Z][a-zA-Z0-9_]*)\}/g, (match, name) =>
    Object.hasOwn(arguments_, name) ? String(arguments_[name]) : match)
}

export async function getServerCopy(preferred?: string) {
  let properties: Record<string, string> = PROPERTY_DEFAULTS
  if (mongoose.connection.readyState === 1) {
    try {
      const current = await AppProperties.findById('global').maxTimeMS(1000).lean()
      properties = { ...PROPERTY_DEFAULTS, ...(current?.published ?? {}) }
    } catch { /* Keep bundled wording. */ }
  }
  return (key: string, arguments_: Record<string, unknown> = {}, language = preferred) => {
    const value = translateTemplate(language, key, properties[key] ?? PROPERTY_DEFAULTS[key] ?? key)
    // One pass prevents placeholder-like user data from becoming a template.
    return value.replace(/\{([a-zA-Z][a-zA-Z0-9_]*)\}/g, (match, name) =>
      Object.hasOwn(arguments_, name) ? String(arguments_[name]) : match)
  }
}
