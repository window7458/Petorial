import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:petorial/features/care/care_search.dart';

/// 웹 체험판(demo/chat/search.js)과 앱의 답이 같은지 확인해요.
/// 기대값 갱신: node test/fixtures/care_expected.js
void main() {
  final docs = [
    for (final j in jsonDecode(
        File('assets/data/chunks.json').readAsStringSync()) as List)
      CareDoc(j as Map<String, dynamic>)
  ];
  final search = CareSearch(docs);
  final rows = jsonDecode(
      File('test/fixtures/care_expected.json').readAsStringSync()) as List;

  test('질문 ${rows.length}개의 답·응급 여부가 웹과 같다', () {
    for (final r in rows) {
      final got = search.search(r['q'] as String);
      expect(
        [got.top?.id, got.emergency, got.note, got.related.map((d) => d.id)],
        [r['top'], r['emergency'], r['note'], r['related']],
        reason: r['q'] as String,
      );
    }
  });

  test('급한 증상만 병원 창을 띄운다', () {
    expect(search.search('경련을 해요').pop, CarePop.emergency);
    expect(search.search('초콜릿을 먹었어요').pop, CarePop.emergency);
    expect(search.search('포도 먹어도 돼요?').pop, isNull);
    expect(search.search('하루에 밥 몇 번 줘요?').pop, isNull);
  });
}
