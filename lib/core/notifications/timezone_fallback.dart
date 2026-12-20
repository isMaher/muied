import 'package:timezone/timezone.dart' as tz;

/// A timezone for a device whose zone name could not be resolved, chosen
/// from its UTC [offset] so reminders still fire at the right local time.
///
/// UTC+3 (Saudi Arabia, the main market) maps to Asia/Riyadh. Other whole
/// hours map to the fixed Etc/GMT zones (no DST guesses); anything else to
/// the first zone with that offset at [at], then UTC. Needs the timezone
/// database to be initialized.
tz.Location locationForOffset(Duration offset, {DateTime? at}) {
  final ms = (at ?? DateTime.now()).millisecondsSinceEpoch;
  final minutes = offset.inMinutes;
  if (minutes == 180) return tz.getLocation('Asia/Riyadh');
  if (minutes == 0) return tz.UTC;
  if (minutes % 60 == 0) {
    final h = minutes ~/ 60;
    // Etc/GMT signs are inverted: Etc/GMT-3 is UTC+3.
    final name = h > 0 ? 'Etc/GMT-$h' : 'Etc/GMT+${-h}';
    final loc = tz.timeZoneDatabase.locations[name];
    if (loc != null) return loc;
  }
  for (final loc in tz.timeZoneDatabase.locations.values) {
    if (loc.timeZone(ms).offset == offset) return loc;
  }
  return tz.UTC;
}
