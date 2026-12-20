import 'package:frontend/core/config/app_properties.dart';

const symptomLabels = {
  'HEAVY_MENSTRUAL_BLEEDING': 'Heavy Menstrual Bleeding',
  'BLACK_OR_BLOODY_STOOL': 'Black or Bloody Stool',
  'SEVERE_HEADACHE': 'Severe Headache',
  'SEVERE_STOMACH_PAIN': 'Severe Stomach Pain',
  'JOINT_PAIN_DISCOMFORT_OR_SWELLING': 'Joint Pain, Discomfort or Swelling',
  'VOMITING_OF_BLOOD': 'Vomiting of Blood',
  'COUGHING_UP_BLOOD': 'Coughing up Blood',
  'BRUISING_WITHOUT_INJURY': 'Bruising without Injury',
  'DIZZINESS_OR_WEAKNESS': 'Dizziness or Weakness',
  'VISION_CHANGES': 'Vision Changes',
};

String healthDescription(Map<dynamic, dynamic> log, String description) {
  final codes = log['symptom_codes'];
  if (log['type'] != 'SIDE_EFFECT' ||
      codes is! List ||
      codes.isEmpty ||
      !codes.every(symptomLabels.containsKey)) {
    return description;
  }
  final labels = codes.map((code) => symptomLabels[code]!);
  final canonical = labels.join(', ');
  if (!description.startsWith(canonical)) return description;
  // Only the structured prefix belongs to the catalogue. Never translate notes.
  final suffix = description.substring(canonical.length);
  return labels.map((label) => AppCopy.label(label)).join(', ') + suffix;
}
