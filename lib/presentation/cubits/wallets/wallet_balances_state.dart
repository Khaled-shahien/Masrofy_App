import 'package:equatable/equatable.dart';

import '../../../domain/entities/wallet_balance_summary.dart';

enum WalletBalancesStatus { initial, loading, ready, failure }

/// Why the last wallet operation failed (mapped to localized text in the UI).
enum WalletBalancesFailure { load, save }

class WalletBalancesState extends Equatable {
  const WalletBalancesState({
    this.status = WalletBalancesStatus.initial,
    this.summaries = const [],
    this.isSaving = false,
    this.failure,
  });

  final WalletBalancesStatus status;
  final List<WalletBalanceSummary> summaries;
  final bool isSaving;
  final WalletBalancesFailure? failure;

  WalletBalancesState copyWith({
    WalletBalancesStatus? status,
    List<WalletBalanceSummary>? summaries,
    bool? isSaving,
    WalletBalancesFailure? failure,
    bool clearFailure = false,
  }) {
    return WalletBalancesState(
      status: status ?? this.status,
      summaries: summaries ?? this.summaries,
      isSaving: isSaving ?? this.isSaving,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    summaries,
    isSaving,
    failure,
  ];
}
