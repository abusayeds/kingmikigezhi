/// Readable label for a family relationship value from the API.
///
/// The API enum values are not display-friendly ("Spous", "ChildSophia"),
/// so screens show these labels instead. The client's four choices map to
/// the stored values: Child = ChildStephanie, Spouse = Spous,
/// Grandchild = ChildSophia, Other = Other.
String relationshipLabel(String? value) {
  switch ((value ?? '').trim()) {
    case 'Self':
      return 'Self';
    case 'Spous':
      return 'Spouse';
    case 'ChildStephanie':
      return 'Child';
    case 'ChildSophia':
      return 'Grandchild';
    case 'Other':
      return 'Other';
    case '':
      return 'Member';
    default:
      return value!.trim();
  }
}
