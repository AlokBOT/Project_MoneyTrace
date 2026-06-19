/// MoneyTrace - SplitUser Model
///
/// Represents a single participant in a bill split.
/// Used by the split logic to track locked/unlocked amounts.
library;

import 'package:equatable/equatable.dart';

class SplitUser extends Equatable {
  final String id;
  final String name;
  final double amount;
  final bool isLocked;

  const SplitUser({
    required this.id,
    required this.name,
    this.amount = 0.0,
    this.isLocked = false,
  });

  SplitUser copyWith({
    String? id,
    String? name,
    double? amount,
    bool? isLocked,
  }) {
    return SplitUser(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      isLocked: isLocked ?? this.isLocked,
    );
  }

  @override
  List<Object?> get props => [id, name, amount, isLocked];
}
