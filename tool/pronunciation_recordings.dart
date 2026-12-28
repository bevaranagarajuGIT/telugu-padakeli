// Validates and safely imports future Telugu pronunciation recordings.
//
//   dart run tool/pronunciation_recordings.dart validate [--source DIR] [--out DIR]
//   dart run tool/pronunciation_recordings.dart import --source DIR [--out DIR]
//
// The tool never edits assets/data/pronunciation_pack.json, never marks a
// recording reviewed and never overwrites an existing file. Imported files stay
// hidden in the app until a person completes native-speaker review and
// distribution permission and updates the manifest by hand.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:telugu_padakeli/services/pcm_wav.dart';

const manifestPath = 'assets/data/pronunciation_pack.json';
const recordingDirectory = 'assets/audio/pronunciation';

/// Reviewer-facing meanings; the manifest stores only the Telugu text.
const englishMeanings = <String, String>{
  'letter-a': 'Vowel a (short)',
  'letter-aa': 'Vowel aa (long)',
  'letter-i': 'Vowel i (short)',
  'letter-ka': 'Consonant ka',
  'letter-chi': 'Syllable chi (not bare cha)',
  'word-arati': 'banana',
  'word-aavu': 'cow',
  'word-illu': 'house',
  'word-kalam': 'pen',
  'word-chiluka': 'parrot',
  'word-maamidi': 'mango',
};

class ManifestEntry {
  ManifestEntry(Map<String, dynamic> json)
    : id = json['id'] as String,
      text = json['text'] as String,
      asset = json['asset'] as String,
      status = json['status'] as String,
      nativeSpeakerReviewed = json['nativeSpeakerReviewed'] == true,
      distributionPermission = json['distributionPermission'] == true,
      license = json['license'] is String ? json['license'] as String : '';

  final String id;
  final String text;
  final String asset;
  final String status;
  final bool nativeSpeakerReviewed;
  final bool distributionPermission;
  final String license;

  bool get isPending => status == 'pending-recording';
  bool get isWord => id.startsWith('word-');
  String get fileName => '$id.wav';
}

List<ManifestEntry> parseManifest(String source) {
  final data = jsonDecode(source) as Map<String, dynamic>;
  return [
    for (final entry in data['clips'] as List)
      ManifestEntry(entry as Map<String, dynamic>),
  ];
}

class RecordingAnalysis {
  final errors = <String>[];
  final warnings = <String>[];
  Duration? duration;
  int? channels;
  int? sampleRate;
  double? peakDbfs;
  double? rmsDbfs;
  double? leadingSilence;
  double? trailingSilence;
  double? silenceRatio;
  int clippedSamples = 0;
  String? fingerprint;

  String get status => errors.isNotEmpty
      ? 'FAIL'
      : warnings.isNotEmpty
      ? 'PASS WITH WARNINGS'
      : 'PASS';
}

double _db(double linear) =>
    linear <= 0 ? -120 : 20 * math.log(linear) / math.ln10;

/// Analyzes one candidate recording. [isWord] widens the expected length.
RecordingAnalysis analyzeRecording(Uint8List bytes, {required bool isWord}) {
  final result = RecordingAnalysis();
  final PcmWav wav;
  try {
    wav = PcmWav.parse(bytes);
  } on FormatException catch (error) {
    result.errors.add('Corrupt or unsupported WAV: ${error.message}');
    return result;
  }
  result
    ..duration = wav.duration
    ..channels = wav.channels
    ..sampleRate = wav.sampleRate;
  if (wav.channels != 1) result.warnings.add('Stereo; mono is preferred.');
  if (wav.sampleRate != 44100 && wav.sampleRate != 48000) {
    result.warnings.add(
      'Sample rate ${wav.sampleRate} Hz; 44.1 or 48 kHz preferred.',
    );
  }

  final frames = wav.frameCount;
  final mono = Float64List(frames);
  var peak = 0;
  var energy = 0.0;
  var run = 0;
  var longestRun = 0;
  for (var f = 0; f < frames; f++) {
    var sum = 0;
    for (var c = 0; c < wav.channels; c++) {
      final s = wav.samples[f * wav.channels + c];
      final magnitude = s.abs();
      peak = math.max(peak, magnitude);
      if (magnitude >= 32700) {
        result.clippedSamples++;
        run++;
        longestRun = math.max(longestRun, run);
      } else {
        run = 0;
      }
      sum += s;
    }
    final value = sum / wav.channels / 32768;
    mono[f] = value;
    energy += value * value;
  }
  result
    ..peakDbfs = _db(peak / 32768)
    ..rmsDbfs = _db(math.sqrt(energy / frames));

  // Fingerprint (FNV-1a 64-bit, wrapping arithmetic) of the PCM samples.
  var hash = -3750763034362895579; // 0xcbf29ce484222325 as signed int64.
  for (final s in wav.samples) {
    hash ^= s & 0xffff;
    hash *= 0x100000001b3;
  }
  result.fingerprint = hash.toUnsigned(64).toRadixString(16).padLeft(16, '0');

  final seconds = frames / wav.sampleRate;
  if (seconds < 0.2) {
    result.errors.add('Too short (${seconds.toStringAsFixed(2)} s).');
  } else if (seconds > 6) {
    result.errors.add('Too long (${seconds.toStringAsFixed(2)} s).');
  } else {
    final (low, high) = isWord ? (0.4, 3.0) : (0.3, 2.0);
    if (seconds < low || seconds > high) {
      result.warnings.add(
        'Unexpected duration ${seconds.toStringAsFixed(2)} s '
        '(expected $low–$high s).',
      );
    }
  }

  if (peak < 32768 * 0.0056) {
    result.errors.add('Empty or silent recording (peak below −45 dBFS).');
    return result;
  }
  if (longestRun >= 3) {
    result.errors.add(
      'Potential clipping: ${result.clippedSamples} full-scale samples, '
      '$longestRun in a row.',
    );
  } else if (result.clippedSamples > 0) {
    result.warnings.add(
      '${result.clippedSamples} isolated full-scale samples.',
    );
  }
  if (result.peakDbfs! < -20) {
    result.warnings.add(
      'Quiet recording (peak ${result.peakDbfs!.toStringAsFixed(1)} dBFS).',
    );
  }

  // 10 ms windows; silence is 40 dB below the peak or under −50 dBFS.
  final window = math.max(1, wav.sampleRate ~/ 100);
  final threshold = math.max(peak / 32768 * 0.01, 0.00316);
  final active = <bool>[];
  for (var start = 0; start < frames; start += window) {
    final end = math.min(frames, start + window);
    var sum = 0.0;
    for (var i = start; i < end; i++) {
      sum += mono[i] * mono[i];
    }
    active.add(math.sqrt(sum / (end - start)) >= threshold);
  }
  final first = active.indexOf(true);
  final last = active.lastIndexOf(true);
  result
    ..leadingSilence = first * window / wav.sampleRate
    ..trailingSilence = (active.length - 1 - last) * window / wav.sampleRate
    ..silenceRatio = active.where((a) => !a).length / active.length;
  final voiced = (last - first + 1) * window / wav.sampleRate;
  if (voiced < 0.12) {
    result.errors.add(
      'Almost no audible content (${voiced.toStringAsFixed(2)} s).',
    );
  }
  for (final (label, value) in [
    ('Leading', result.leadingSilence!),
    ('Trailing', result.trailingSilence!),
  ]) {
    if (value > 1.5) {
      result.errors.add(
        'Excessive ${label.toLowerCase()} silence '
        '(${value.toStringAsFixed(2)} s).',
      );
    } else if (value > (label == 'Leading' ? 0.5 : 0.7)) {
      result.warnings.add(
        '$label silence ${value.toStringAsFixed(2)} s; trim closer.',
      );
    }
  }
  if (result.silenceRatio! > 0.6) {
    result.warnings.add(
      '${(result.silenceRatio! * 100).round()}% of the file is silence.',
    );
  }
  return result;
}

class RecordingRow {
  RecordingRow(this.entry);
  final ManifestEntry entry;
  String recordingStatus = 'MISSING';
  RecordingAnalysis? analysis;
  final notes = <String>[];

  String get technicalStatus => analysis?.status ?? 'NOT RUN';
}

class ValidationRun {
  final rows = <RecordingRow>[];
  final problems = <String>[];
  final imported = <String>[];

  bool get hasErrors =>
      problems.isNotEmpty ||
      rows.any((row) => row.analysis?.errors.isNotEmpty ?? false);
}

/// Validates installed recordings under [root] and, optionally, candidates in
/// [source]. When [import] is true, technically valid candidates for pending
/// entries are copied into empty slots only.
ValidationRun validateRecordings({
  required Directory root,
  Directory? source,
  bool import = false,
}) {
  final run = ValidationRun();
  final entries = parseManifest(
    File('${root.path}/$manifestPath').readAsStringSync(),
  );
  final byFile = {for (final e in entries) e.fileName: e};
  final installed = Directory('${root.path}/$recordingDirectory');
  final fingerprints = <String, String>{};

  void checkDuplicate(String label, RecordingAnalysis analysis) {
    final key = analysis.fingerprint;
    if (key == null) return;
    final other = fingerprints[key];
    if (other != null) {
      analysis.errors.add('Duplicate audio: identical samples to $other.');
    } else {
      fingerprints[key] = label;
    }
  }

  Set<String> exactNames(Directory? directory) =>
      directory == null || !directory.existsSync()
      ? <String>{}
      : {
          for (final file in directory.listSync().whereType<File>())
            file.uri.pathSegments.last,
        };

  // Exact, case-sensitive names: Android asset lookup is case-sensitive even
  // when the development file system is not.
  final installedNames = exactNames(installed);
  final sourceNames = exactNames(source);
  for (final (label, names) in [
    ('installed', installedNames),
    ('source', sourceNames),
  ]) {
    for (final name in names) {
      if (label == 'installed' && name.endsWith('.txt')) continue;
      if (!byFile.containsKey(name)) {
        run.problems.add(
          '$label file "$name" does not match a manifest ID '
          '(expected lowercase <id>.wav).',
        );
      }
    }
  }

  // Pass 1: installed files, so later candidates are compared against them.
  for (final entry in entries) {
    final row = RecordingRow(entry);
    run.rows.add(row);
    if (installedNames.contains(entry.fileName)) {
      row.recordingStatus = 'INSTALLED';
      row.analysis = analyzeRecording(
        File('${installed.path}/${entry.fileName}').readAsBytesSync(),
        isWord: entry.isWord,
      );
      checkDuplicate('installed ${entry.fileName}', row.analysis!);
      if (entry.isPending) {
        row.notes.add(
          'Installed but manifest is pending; the app keeps it hidden.',
        );
      }
    } else if (!entry.isPending) {
      run.problems.add(
        '${entry.id} is marked reviewed but ${entry.asset} is missing; '
        'the pronunciation pack will fail to load.',
      );
    }
    if (!entry.isPending &&
        (!entry.nativeSpeakerReviewed ||
            !entry.distributionPermission ||
            entry.license.trim().isEmpty)) {
      run.problems.add('${entry.id} is reviewed with incomplete approval.');
    }
  }

  // Pass 2: candidates, imported only into empty pending slots.
  for (final row in run.rows) {
    final entry = row.entry;
    if (source == null || !sourceNames.contains(entry.fileName)) continue;
    final candidate = File('${source.path}/${entry.fileName}');
    final target = File('${installed.path}/${entry.fileName}');
    final analysis = analyzeRecording(
      candidate.readAsBytesSync(),
      isWord: entry.isWord,
    );
    checkDuplicate('source ${entry.fileName}', analysis);
    if (row.analysis == null) {
      row
        ..analysis = analysis
        ..recordingStatus = 'CANDIDATE';
    } else {
      row.notes.add('Source candidate ignored: an installed file exists.');
    }
    if (!import) continue;
    if (!entry.isPending) {
      row.notes.add('Not imported: entry is not pending.');
    } else if (target.existsSync()) {
      row.notes.add('Not imported: existing file is never overwritten.');
    } else if (analysis.errors.isNotEmpty) {
      row.notes.add('Not imported: technical validation failed.');
    } else {
      installed.createSync(recursive: true);
      candidate.copySync(target.path);
      row
        ..recordingStatus = 'IMPORTED'
        ..notes.add('Imported. Manifest unchanged; still pending review.');
      run.imported.add(entry.fileName);
    }
  }
  return run;
}

String _reviewStatus(ManifestEntry e) => e.isPending
    ? 'PENDING'
    : e.nativeSpeakerReviewed
    ? 'RECORDED IN MANIFEST - verify signed evidence'
    : 'INCOMPLETE';

String _permissionStatus(ManifestEntry e) => e.isPending
    ? 'PENDING'
    : e.distributionPermission && e.license.trim().isNotEmpty
    ? 'RECORDED IN MANIFEST: ${e.license}'
    : 'INCOMPLETE';

String _csv(String value) => '"${value.replaceAll('"', '""')}"';

/// UTF-8 checklist with a byte-order mark so Excel keeps Telugu intact.
String renderChecklistCsv(ValidationRun run) {
  final lines = [
    [
      'Manifest ID',
      'Telugu Text',
      'English Meaning',
      'Expected Filename',
      'Expected Asset Path',
      'Recording Status',
      'Technical Validation Status',
      'Duration (s)',
      'Native Speaker Review Status',
      'Distribution Permission Status',
      'Notes',
    ].map(_csv).join(','),
  ];
  for (final row in run.rows) {
    final e = row.entry;
    final a = row.analysis;
    lines.add(
      [
        e.id,
        e.text,
        englishMeanings[e.id] ?? 'NEEDS ENTRY',
        e.fileName,
        e.asset,
        row.recordingStatus,
        row.technicalStatus,
        a?.duration == null
            ? ''
            : (a!.duration!.inMicroseconds / 1e6).toStringAsFixed(2),
        _reviewStatus(e),
        _permissionStatus(e),
        [...?a?.errors, ...?a?.warnings, ...row.notes].join(' | '),
      ].map(_csv).join(','),
    );
  }
  return '\uFEFF${lines.join('\r\n')}\r\n';
}

String renderReport(ValidationRun run, {required String mode}) {
  final b = StringBuffer()
    ..writeln('# Pronunciation recording validation')
    ..writeln()
    ..writeln(
      'Mode: `$mode`. Manifest is read-only to this tool; no entry was '
      'approved or changed.',
    )
    ..writeln();
  final missing = run.rows.where((r) => r.recordingStatus == 'MISSING');
  b
    ..writeln('| Summary | Count |')
    ..writeln('| --- | --- |')
    ..writeln('| Manifest entries | ${run.rows.length} |')
    ..writeln(
      '| Pending review | ${run.rows.where((r) => r.entry.isPending).length} |',
    )
    ..writeln('| Missing recordings | ${missing.length} |')
    ..writeln('| Imported this run | ${run.imported.length} |')
    ..writeln(
      '| Technical failures | '
      '${run.rows.where((r) => r.technicalStatus == 'FAIL').length} |',
    )
    ..writeln('| Manifest/file problems | ${run.problems.length} |')
    ..writeln();
  if (run.problems.isNotEmpty) {
    b.writeln('## Problems');
    for (final p in run.problems) {
      b.writeln('- $p');
    }
    b.writeln();
  }
  b
    ..writeln('## Recordings')
    ..writeln()
    ..writeln(
      '| ID | Telugu | File | Recording | Technical | Duration | Peak dBFS '
      '| Lead/Tail silence s | Findings |',
    )
    ..writeln('| --- | --- | --- | --- | --- | --- | --- | --- | --- |');
  for (final row in run.rows) {
    final a = row.analysis;
    String n(double? v, [int digits = 2]) =>
        v == null ? '' : v.toStringAsFixed(digits);
    b.writeln(
      '| ${row.entry.id} | ${row.entry.text} | `${row.entry.fileName}` '
      '| ${row.recordingStatus} | ${row.technicalStatus} '
      '| ${a?.duration == null ? '' : n(a!.duration!.inMicroseconds / 1e6)} '
      '| ${n(a?.peakDbfs, 1)} '
      '| ${a?.leadingSilence == null ? '' : '${n(a!.leadingSilence)}/${n(a.trailingSilence)}'} '
      '| ${[...?a?.errors, ...?a?.warnings, ...row.notes].join('; ')} |',
    );
  }
  return b.toString();
}

void main(List<String> args) {
  if (args.isEmpty || !{'validate', 'import'}.contains(args.first)) {
    stderr.writeln(
      'Usage: dart run tool/pronunciation_recordings.dart '
      '<validate|import> [--source DIR] [--out DIR]',
    );
    exitCode = 64;
    return;
  }
  String? option(String name) {
    final index = args.indexOf(name);
    return index >= 0 && index + 1 < args.length ? args[index + 1] : null;
  }

  final mode = args.first;
  final source = option('--source');
  if (mode == 'import' && source == null) {
    stderr.writeln('import requires --source DIR.');
    exitCode = 64;
    return;
  }
  final out = Directory(option('--out') ?? 'build/pronunciation_validation')
    ..createSync(recursive: true);
  final run = validateRecordings(
    root: Directory.current,
    source: source == null ? null : Directory(source),
    import: mode == 'import',
  );
  File(
    '${out.path}/PRONUNCIATION_VALIDATION.md',
  ).writeAsStringSync(renderReport(run, mode: mode));
  File(
    '${out.path}/RECORDING_CHECKLIST.csv',
  ).writeAsStringSync(renderChecklistCsv(run));
  stdout.writeln(
    '${run.rows.length} entries, '
    '${run.rows.where((r) => r.recordingStatus == 'MISSING').length} missing, '
    '${run.imported.length} imported, '
    '${run.hasErrors ? 'ERRORS FOUND' : 'no technical errors'}. '
    'Reports: ${out.path}',
  );
  if (run.hasErrors) exitCode = 1;
}
