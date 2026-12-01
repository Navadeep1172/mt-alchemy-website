import 'package:flutter_test/flutter_test.dart';
import 'package:mt_alchemy_website/data.dart';
import 'package:mt_alchemy_website/lecture_notes.dart';

void main() {
  test('lecture notes generate a downloadable PDF for every lesson type', () {
    final course = courses.first;
    for (final lesson in course.curriculum) {
      final text = lectureNotesText(course, lesson);
      expect(text, contains('MT ALCHEMY'));
      expect(text, contains(lesson.title));
      expect(text, contains(course.instructor));

      final pdf = buildLectureNotesPdf(lesson.title, text);
      final content = String.fromCharCodes(pdf);
      expect(content.startsWith('%PDF-1.4'), isTrue);
      expect(content, contains('/Length'));
      expect(content, contains('startxref'));
      expect(content.trimRight().endsWith('%%EOF'), isTrue);
    }
  });
}
