import 'dart:math';

import 'sim_state.dart';
import 'stat.dart';

class ReadinessPart {
  const ReadinessPart(
    this.emoji,
    this.label,
    this.score,
    this.weight,
    this.tip,
  );
  final String emoji;
  final String label;

  /// 0~1
  final double score;

  /// 총점에서 차지하는 비중 (합 100)
  final int weight;
  final String tip;
}

/// 입양 준비도: 체험 기록으로 계산한 0~100점.
class Readiness {
  const Readiness(this.total, this.parts, this.headline);
  final int total;
  final List<ReadinessPart> parts;
  final String headline;

  factory Readiness.of(SimState s) {
    final care = s.totalHours < 1
        ? 0.5
        : (s.goodHours / s.totalHours).clamp(0.0, 1.0);
    final carePenalty = min(0.3, s.accidents * 0.05);
    final events = s.eventsTotal == 0 ? 0.0 : s.eventsCorrect / s.eventsTotal;
    final days = max(1.0, s.elapsedDays);
    final walk =
        min(1.0, s.walks / (days * 1.5)) * 0.7 + s.pottyTraining / 100 * 0.3;
    final bond = s.stats[Stat.bond] / 100;
    final exp = min(1.0, s.elapsedDays / 7);
    final money = s.wallet < 0 ? 0.2 : max(0.0, 1 - s.overfeeds * 0.08);

    final parts = [
      ReadinessPart(
        '🍖',
        '꾸준한 돌봄',
        max(0, care - carePenalty),
        30,
        care < 0.7 ? '배고픔·배변·청결이 나빠지기 전에 미리 챙겨 주세요.' : '상태를 안정적으로 유지하고 있어요.',
      ),
      ReadinessPart(
        '⚠️',
        '돌발 상황 대처',
        events,
        25,
        s.eventsTotal == 0
            ? '아직 돌발 상황을 겪지 않았어요. 체험을 계속해 보세요.'
            : '${s.eventsTotal}번 중 ${s.eventsCorrect}번 올바르게 대처했어요.',
      ),
      ReadinessPart(
        '🦮',
        '산책·배변 습관',
        walk,
        15,
        s.pottyTraining < 50
            ? '산책 중 킁킁대면 멈춰 기다리고, 볼일을 마치면 바로 칭찬해 실외배변을 가르쳐 보세요.'
            : walk < 0.7
            ? '하루 1~2번 산책은 배변과 스트레스 해소에 꼭 필요해요.'
            : '산책과 실외배변 습관이 잘 잡혀 있어요.',
      ),
      ReadinessPart(
        '💗',
        '교감',
        bond,
        15,
        bond < 0.6 ? '쓰다듬기, 놀이, 빗질로 친해져 보세요.' : '강아지가 보호자를 믿고 있어요.',
      ),
      ReadinessPart(
        '💰',
        '비용 관리',
        money,
        5,
        s.wallet < 0
            ? '예산을 넘었어요. 비용 리포트를 확인해 보세요.'
            : (s.overfeeds > 0
                  ? '과식·간식 과다가 ${s.overfeeds}번 있었어요.'
                  : '계획적으로 쓰고 있어요.'),
      ),
      ReadinessPart(
        '📅',
        '체험 기간',
        exp,
        10,
        exp < 1 ? '7일 이상 체험하면 생활 패턴을 더 잘 알 수 있어요.' : '7일 체험을 마쳤어요!',
      ),
    ];
    final total = parts
        .fold<double>(0, (a, p) => a + p.score * p.weight)
        .round()
        .clamp(0, 100);
    final headline = switch (total) {
      < 40 => '아직은 연습이 더 필요해요',
      < 70 => '조금만 더 준비하면 입양할 수 있어요!',
      < 90 => '입양 준비가 거의 끝났어요',
      _ => '준비 완료! 이제 가족을 맞이할 수 있어요',
    };
    return Readiness(total, parts, headline);
  }
}
