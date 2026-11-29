import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../data/import/csv_file_picker.dart';
import '../../../data/import/csv_import_service.dart';
import '../../../domain/usecases/import/csv_import_plan.dart';
import '../../../domain/usecases/import/csv_table.dart';

enum CsvImportStatus { picking, cancelled, reviewing, importing, done, failed }

enum CsvImportError {
  invalidFile,
  tooLarge,
  unreadable,
  tooManyRows,
  saveFailed,
}

class CsvImportState extends Equatable {
  const CsvImportState({
    this.status = CsvImportStatus.picking,
    this.source,
    this.mapping,
    this.accountId,
    this.preview = const CsvImportPreview([]),
    this.error,
    this.importedCount = 0,
  });

  final CsvImportStatus status;
  final CsvImportSource? source;
  final CsvColumnMapping? mapping;
  final String? accountId;
  final CsvImportPreview preview;
  final CsvImportError? error;
  final int importedCount;

  int get readyCount => preview.count(CsvRowStatus.ready);

  bool get canImport =>
      status == CsvImportStatus.reviewing &&
      accountId != null &&
      readyCount > 0;

  CsvImportState copyWith({
    CsvImportStatus? status,
    CsvImportSource? source,
    CsvColumnMapping? mapping,
    String? accountId,
    CsvImportPreview? preview,
    CsvImportError? error,
    bool clearError = false,
    int? importedCount,
  }) => CsvImportState(
    status: status ?? this.status,
    source: source ?? this.source,
    mapping: mapping ?? this.mapping,
    accountId: accountId ?? this.accountId,
    preview: preview ?? this.preview,
    error: clearError ? null : error ?? this.error,
    importedCount: importedCount ?? this.importedCount,
  );

  @override
  List<Object?> get props => [
    status,
    source?.fileKey,
    mapping,
    accountId,
    preview,
    error,
    importedCount,
  ];
}

/// Pick → map columns → review → import. The preview is rebuilt on every
/// change and nothing is written before [importRows].
class CsvImportCubit extends Cubit<CsvImportState> {
  CsvImportCubit({
    required CsvImportService service,
    CategoryNameResolver? localizedName,
    DateTime Function()? now,
  }) : _service = service,
       _localizedName = localizedName,
       _now = now ?? DateTime.now,
       super(const CsvImportState());

  final CsvImportService _service;
  final CategoryNameResolver? _localizedName;
  final DateTime Function() _now;

  /// [accountId] is the default target account (the user can change it).
  Future<void> pick({String? accountId}) async {
    emit(const CsvImportState());
    try {
      final source = await _service.pickAndRead();
      if (source == null) {
        emit(state.copyWith(status: CsvImportStatus.cancelled));
        return;
      }
      _emitPreview(
        state.copyWith(
          status: CsvImportStatus.reviewing,
          source: source,
          mapping: source.suggestedMapping,
          accountId: accountId,
        ),
      );
    } on CsvFilePickerException catch (error) {
      emit(
        state.copyWith(
          status: CsvImportStatus.failed,
          error: error.failure == CsvFilePickerFailure.tooLarge
              ? CsvImportError.tooLarge
              : CsvImportError.invalidFile,
        ),
      );
    } on CsvReadException catch (error) {
      emit(
        state.copyWith(
          status: CsvImportStatus.failed,
          error: error.failure == CsvReadFailure.tooManyRows
              ? CsvImportError.tooManyRows
              : CsvImportError.unreadable,
        ),
      );
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('csv-import', error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          status: CsvImportStatus.failed,
          error: CsvImportError.unreadable,
        ),
      );
    }
  }

  void updateMapping(CsvColumnMapping mapping) {
    if (state.status != CsvImportStatus.reviewing) {
      return;
    }
    final source = state.source!;
    // Re-detect the date format when the date column or header changes.
    final previous = state.mapping;
    final adjusted =
        previous != null &&
            (previous.dateColumn != mapping.dateColumn ||
                previous.hasHeader != mapping.hasHeader) &&
            previous.dateFormat == mapping.dateFormat
        ? mapping.copyWith(
            dateFormat: detectCsvDateFormat(source.table, mapping),
          )
        : mapping;
    _emitPreview(state.copyWith(mapping: adjusted));
  }

  void selectAccount(String accountId) {
    if (state.status != CsvImportStatus.reviewing) {
      return;
    }
    _emitPreview(state.copyWith(accountId: accountId));
  }

  Future<void> importRows() async {
    if (!state.canImport) {
      return;
    }
    final preview = state.preview;
    emit(state.copyWith(status: CsvImportStatus.importing, clearError: true));
    try {
      final count = await _service.commit(preview);
      emit(state.copyWith(status: CsvImportStatus.done, importedCount: count));
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('csv-import', error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          status: CsvImportStatus.reviewing,
          error: CsvImportError.saveFailed,
        ),
      );
    }
  }

  void _emitPreview(CsvImportState next) {
    final source = next.source;
    final mapping = next.mapping;
    final accountId = next.accountId;
    if (source == null || mapping == null || accountId == null) {
      emit(next.copyWith(preview: const CsvImportPreview([])));
      return;
    }
    emit(
      next.copyWith(
        clearError: true,
        preview: buildCsvImportPreview(
          table: source.table,
          mapping: mapping,
          accountId: accountId,
          fileKey: source.fileKey,
          categories: source.categories,
          existing: source.existing,
          now: _now(),
          localizedName: _localizedName,
        ),
      ),
    );
  }
}
