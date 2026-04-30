import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:work_register/models/work_session.dart';

class CsvExportService {
  Future<File> exportSessions(List<WorkSession> sessions) async {
    final rows = <List<Object?>>[
      [
        'ID',
        'Clock In',
        'Clock Out',
        'Worked Hours',
        'Note',
        'Latitude',
        'Longitude',
      ],
      ...sessions.map(_toRow),
    ];

    final csv = _rowsToCsv(rows);
    final directory = await getTemporaryDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File('${directory.path}/work_register_$timestamp.csv');

    return file.writeAsString(csv);
  }

  String _rowsToCsv(List<List<Object?>> rows) {
    return rows
        .map(
          (row) => row
              .map((cell) => _escapeCsvCell(cell?.toString() ?? ''))
              .join(','),
        )
        .join('\n');
  }

  String _escapeCsvCell(String cell) {
    final escaped = cell.replaceAll('"', '""');
    final needsWrapping =
        escaped.contains(',') ||
        escaped.contains('"') ||
        escaped.contains('\n');
    return needsWrapping ? '"$escaped"' : escaped;
  }

  List<Object?> _toRow(WorkSession session) {
    final workedHours = session.workedDuration == null
        ? ''
        : (session.workedDuration!.inMinutes / 60).toStringAsFixed(2);

    return [
      session.id,
      session.clockIn.toIso8601String(),
      session.clockOut?.toIso8601String() ?? '',
      workedHours,
      session.note ?? '',
      session.latitude ?? '',
      session.longitude ?? '',
    ];
  }
}
