import translations from '@alias/config/localized-copy.json'

export const languages = Object.keys(translations)

export function requestLanguage(header?: string, fallback?: string): string {
  const code = header?.split(/[-,;]/)[0]?.trim().toLowerCase()
  if (code && languages.includes(code)) return code
  const fallbackCode = fallback?.split(/[-,;]/)[0]?.trim().toLowerCase()
  return fallbackCode && languages.includes(fallbackCode) ? fallbackCode : 'en'
}

export const symptoms = {
  HEAVY_MENSTRUAL_BLEEDING: 'Heavy Menstrual Bleeding',
  BLACK_OR_BLOODY_STOOL: 'Black or Bloody Stool',
  SEVERE_HEADACHE: 'Severe Headache',
  SEVERE_STOMACH_PAIN: 'Severe Stomach Pain',
  JOINT_PAIN_DISCOMFORT_OR_SWELLING: 'Joint Pain, Discomfort or Swelling',
  VOMITING_OF_BLOOD: 'Vomiting of Blood',
  COUGHING_UP_BLOOD: 'Coughing up Blood',
  BRUISING_WITHOUT_INJURY: 'Bruising without Injury',
  DIZZINESS_OR_WEAKNESS: 'Dizziness or Weakness',
  VISION_CHANGES: 'Vision Changes',
} as const

export const symptomCodes = Object.keys(symptoms) as [keyof typeof symptoms, ...(keyof typeof symptoms)[]]
