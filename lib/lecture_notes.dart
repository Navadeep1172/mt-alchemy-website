import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data.dart';
import 'theme.dart';
import 'video_embed.dart';

/// Learner-facing notes for one lesson, generated from the course content so
/// every lesson has a downloadable handout without a separate CMS.
String lectureNotesText(Course course, CurriculumItem lesson) {
  final b = StringBuffer()
    ..writeln('MT ALCHEMY')
    ..writeln("We don't just run activities. We shift mindsets, behaviours, and team culture.")
    ..writeln()
    ..writeln('LECTURE NOTES')
    ..writeln('Course: ${course.title}')
    ..writeln('Lesson: ${lesson.title}')
    ..writeln('Instructor: ${course.instructor}')
    ..writeln('Duration: ${course.duration}   Level: ${course.level}')
    ..writeln()
    ..writeln('ABOUT THIS COURSE')
    ..writeln(course.description)
    ..writeln()
    ..writeln('LEARNING OBJECTIVES');
  for (final objective in course.objectives) {
    b.writeln('  - $objective');
  }
  b
    ..writeln()
    ..writeln('LESSON FOCUS')
    ..writeln(_focusFor(lesson.title))
    ..writeln()
    ..writeln('KEY TAKEAWAYS');
  for (final objective in course.objectives.take(3)) {
    b.writeln('  - $objective');
  }
  b
    ..writeln()
    ..writeln('COURSE CURRICULUM');
  for (var i = 0; i < course.curriculum.length; i++) {
    final item = course.curriculum[i];
    final marker = identical(item, lesson) ? '   <-- this lesson' : '';
    b.writeln('  ${i + 1}. ${item.title} (${item.type})$marker');
  }
  b
    ..writeln()
    ..writeln('PRACTICE')
    ..writeln('  1. Pause and write down one insight from this lesson.')
    ..writeln('  2. Apply it in a real conversation this week.')
    ..writeln('  3. Complete the knowledge check in the course player.')
    ..writeln()
    ..writeln('MT Alchemy | People Development Consultancy')
    ..writeln('Generated from the MT Alchemy Learning Hub');
  return b.toString();
}

String _focusFor(String title) {
  final t = title.toLowerCase();
  if (t.contains('empath')) {
    return 'Notice what another person is feeling before you respond. Practise reflecting their meaning back to them without judgement.';
  }
  if (t.contains('mindful') || t.contains('breath')) {
    return 'Use the breath as an anchor when attention drifts. Short, regular practice builds the habit more reliably than long, rare sessions.';
  }
  if (t.contains('lead') || t.contains('vision') || t.contains('feedback')) {
    return 'Clarify the direction, then make it safe for people to speak honestly. Give feedback as a conversation, not a verdict.';
  }
  if (t.contains('listen') || t.contains('communicat') || t.contains('message')) {
    return 'Listen for the meaning beneath the words. Structure your own message so the main point arrives first and the evidence follows.';
  }
  if (t.contains('team') || t.contains('trust') || t.contains('collaborat')) {
    return 'Psychological safety is built through small, consistent behaviours: invite dissent, admit mistakes and agree explicit team norms.';
  }
  return 'Watch the lecture, note the ideas that feel relevant to your work, and choose one small action to try before the next lesson.';
}

List<String> _wrap(String text, [int width = 94]) {
  final lines = <String>[];
  for (final raw in text.split('\n')) {
    if (raw.trim().isEmpty) {
      lines.add('');
      continue;
    }
    final indent = raw.substring(0, raw.length - raw.trimLeft().length);
    final buffer = StringBuffer(indent);
    var length = indent.length;
    for (final word in raw.trim().split(RegExp(r'\s+'))) {
      if (length > indent.length && length + word.length + 1 > width) {
        lines.add(buffer.toString());
        buffer.clear();
        buffer.write(indent);
        length = indent.length;
      }
      if (length > indent.length) {
        buffer.write(' ');
        length++;
      }
      buffer.write(word);
      length += word.length;
    }
    lines.add(buffer.toString());
  }
  return lines;
}

String _pdfText(String value) {
  final out = StringBuffer();
  for (final rune in value.runes) {
    if (rune > 127) continue;
    final char = String.fromCharCode(rune);
    if (char == '(' || char == ')' || char == '\\') {
      out.write(String.fromCharCode(92));
    }
    out.write(char);
  }
  return out.toString();
}

/// Builds a small, dependency-free PDF handout that any browser can download.
Uint8List buildLectureNotesPdf(String title, String text) {
  final content = StringBuffer();
  var y = 792.0;
  for (final line in _wrap(text)) {
    if (line.isEmpty) {
      y -= 9;
      continue;
    }
    if (y < 64) break;
    final isBrand = line.startsWith('MT ALCHEMY');
    final isHeading = !isBrand &&
        !line.startsWith(' ') &&
        line == line.toUpperCase() &&
        line.contains(RegExp('[A-Z]'));
    final font = isBrand || isHeading ? 'F2' : 'F1';
    final size = isBrand ? 19.0 : isHeading ? 11.5 : 10.0;
    final step = isBrand ? 32.0 : isHeading ? 21.0 : 14.5;
    content.writeln(
        'BT /$font ${size.toStringAsFixed(1)} Tf 54 ${y.toStringAsFixed(1)} Td (${_pdfText(line)}) Tj ET');
    y -= step;
  }

  final stream = content.toString();
  final streamLength = utf8.encode(stream).length;
  final objects = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
        '/Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>',
    '<< /Length $streamLength >>\nstream\n$stream\nendstream',
  ];

  final pdf = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[0];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(pdf.length);
    pdf.writeln('${i + 1} 0 obj');
    pdf.writeln(objects[i]);
    pdf.writeln('endobj');
  }
  final xref = pdf.length;
  pdf.writeln('xref');
  pdf.writeln('0 ${objects.length + 1}');
  pdf.writeln('0000000000 65535 f ');
  for (final offset in offsets.skip(1)) {
    pdf.writeln('${offset.toString().padLeft(10, '0')} 00000 n ');
  }
  pdf.writeln('trailer');
  pdf.writeln('<< /Size ${objects.length + 1} /Root 1 0 R >>');
  pdf.writeln('startxref');
  pdf.writeln(xref);
  pdf.writeln('%%EOF');
  return Uint8List.fromList(utf8.encode(pdf.toString()));
}

/// Shows the notes preview and lets the learner save them as a PDF.
Future<void> showLectureNotes(
  BuildContext context,
  Course course,
  CurriculumItem lesson,
) {
  final text = lectureNotesText(course, lesson);
  final slug = lesson.title.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
  final filename = 'MTAlchemy_${course.id}_${slug}_notes.pdf';

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Lecture notes', style: heading(22)),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${course.title}  ·  ${lesson.title}',
              style: body(13, color: Brand.grey)),
          const SizedBox(height: 12),
          Container(
            height: 230,
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Brand.mist,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Brand.line),
            ),
            child: SingleChildScrollView(
              child: Text(text,
                  style: const TextStyle(
                      fontFamily: 'monospace', fontSize: 11.5, height: 1.5)),
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: text));
            if (ctx.mounted) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Notes copied to clipboard')));
            }
          },
          icon: const Icon(Icons.copy_outlined, size: 16),
          label: const Text('Copy text'),
        ),
        FilledButton.icon(
          onPressed: () {
            downloadFile(
                filename, buildLectureNotesPdf(lesson.title, text), 'application/pdf');
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Downloaded $filename')));
          },
          icon: const Icon(Icons.download_outlined, size: 16),
          label: const Text('Download PDF'),
        ),
      ],
    ),
  );
}
