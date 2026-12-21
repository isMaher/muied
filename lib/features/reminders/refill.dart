import '../../core/db/database.dart';

extension MedicineRefill on Medicine {
  /// Refill tracking is on and the pills left are at the threshold or below.
  bool get runningLow {
    final left = pillsLeft;
    return left != null && left <= refillAt;
  }
}
