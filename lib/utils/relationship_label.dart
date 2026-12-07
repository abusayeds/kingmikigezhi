/// Readable label for a family relationship value from the API.
///
/// The API enum values are not display-friendly ("Spous", "ChildSophia"),
/// so screens show these labels instead.
String relationshipLabel(String? value) {
  switch ((value ?? '').trim()) {
    case 'Self':
      return 'Self';
    case 'Spous':
      return 'Spouse';
    case 'ChildStephanie':
      return 'Child Stephanie';
    case 'ChildSophia':
      return 'Child Sophia';
    case 'Other':
      return 'Other';
    case '':
      return 'Member';
    default:
      return value!.trim();
  }
}
