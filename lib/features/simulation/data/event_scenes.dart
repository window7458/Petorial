/// 이벤트가 3D 장면에서 어떻게 보이는지, 바르게 대처하면 무엇이 해결되는지.
/// - mess: 바닥에 남는 말썽 자국 (탭하거나 '치우기'로 치움)
/// - act: 그 순간 강아지가 하는 행동 (stage.html playScene)
/// - sick: 진료받을 때까지 계속 보이는 아픈 모습 (stage.html setSick)
/// - walkAct: 산책 중 상황 (stage.html walkAct)
/// - fix: 정답을 고르면 집에 설치되는 해결 소품 (shop_items 의 id). 설치하면 같은 일이 덜 생겨요
library;

class EventScene {
  const EventScene({this.mess, this.act, this.sick, this.walkAct, this.fix});
  final String? mess;
  final String? act;
  final String? sick;
  final String? walkAct;
  final String? fix;
}

const eventScenes = <String, EventScene>{
  // 집 기본 이벤트
  'vomit': EventScene(sick: 'vomit'),
  'limp': EventScene(sick: 'limp', fix: 'stairs'),
  'separation': EventScene(act: 'howl', mess: 'wood', fix: 'nosework'),
  'doorbell': EventScene(act: 'doorBark'),
  // 견종
  'maltese_door': EventScene(act: 'doorBark'),
  'maltese_cough': EventScene(sick: 'cough'),
  'poodle_tissue': EventScene(mess: 'tissue', fix: 'nosework'),
  'poodle_leg': EventScene(sick: 'limp', fix: 'stairs'),
  'shihtzu_sitdown': EventScene(walkAct: 'sitdown'),
  'shihtzu_potty': EventScene(mess: 'pee'),
  'shihtzu_eye': EventScene(sick: 'eye'),
  'jindo_cat': EventScene(act: 'dash', fix: 'doorlock'),
  'jindo_guest': EventScene(act: 'growl'),
  'jindo_itch': EventScene(sick: 'itch'),
  'bichon_zoomies': EventScene(act: 'zoomies', mess: 'knocked', fix: 'nonslip'),
  'bichon_bladder': EventScene(sick: 'squat'),
  'corgi_heel': EventScene(act: 'zoomies'),
  'corgi_beg': EventScene(act: 'beg'),
  'corgi_back': EventScene(sick: 'stiff', fix: 'gate'),
  'shiba_nail': EventScene(act: 'scream'),
  'shiba_stubborn': EventScene(walkAct: 'stubborn'),
  'shiba_eye': EventScene(sick: 'eye'),
  'golden_sock': EventScene(act: 'zoomies', mess: 'sock'),
  'golden_jump': EventScene(act: 'jump'),
  'golden_hip': EventScene(sick: 'stiff'),
  'mix_hide': EventScene(act: 'hide', fix: 'house'),
  'mix_bang': EventScene(act: 'flee', fix: 'harness'),
  'pom_bell': EventScene(act: 'doorBark'),
  'pom_honk': EventScene(sick: 'cough', fix: 'harness'),
  'chi_growl': EventScene(act: 'growl'),
  'chi_hypo': EventScene(sick: 'tremble'),
  'yorkie_doll': EventScene(mess: 'stuffing', fix: 'chewtoy'),
  'yorkie_teeth': EventScene(sick: 'mouth'),
  'dachs_dig': EventScene(act: 'dig', mess: 'soil', fix: 'digbox'),
  'dachs_disc': EventScene(sick: 'drag', fix: 'stairs'),
  'frenchie_snore': EventScene(act: 'snore'),
  'frenchie_heat': EventScene(walkAct: 'heat', sick: 'pant', fix: 'aircon'),
  'beagle_sofa': EventScene(mess: 'cushion', fix: 'nosework'),
  'beagle_trash': EventScene(mess: 'trash', fix: 'trashlid'),
  'beagle_howl': EventScene(act: 'howl', fix: 'nosework'),
  'beagle_ear': EventScene(sick: 'itch'),
  'beagle_seizure': EventScene(sick: 'tremble'),
  'schnauzer_window': EventScene(act: 'windowBark', fix: 'blind'),
  'pancreatitis': EventScene(sick: 'vomit'),
  'spitz_door': EventScene(act: 'doorBark'),
  'spitz_shed': EventScene(mess: 'fur'),
  'bc_chase': EventScene(walkAct: 'chase'),
  'bc_laser': EventScene(act: 'chaseLight', fix: 'chewtoy'),
  'samoyed_howl': EventScene(act: 'howl', mess: 'cushion'),
  'samoyed_sled': EventScene(walkAct: 'sled', fix: 'harness'),
  'heatstroke': EventScene(walkAct: 'heat', sick: 'pant', fix: 'aircon'),
  'lab_table': EventScene(act: 'steal', mess: 'plate'),
  'swallow': EventScene(sick: 'vomit'),
  'oily_beg': EventScene(act: 'beg'),
  'alone_chew': EventScene(act: 'chew', mess: 'wood', fix: 'chewtoy'),
  'matting': EventScene(sick: 'itch'),
};

/// 응급을 미뤄 악화된 단계는 축 늘어진 모습
EventScene? sceneOf(String id) =>
    eventScenes[id] ??
    (id.endsWith('_worse') ? const EventScene(sick: 'lethargic') : null);

/// 말썽 자국 이름
const messNames = {
  'tissue': '풀린 휴지',
  'stuffing': '인형 솜',
  'soil': '파헤친 흙',
  'knocked': '넘어진 화분',
  'trash': '쏟아진 쓰레기',
  'cushion': '뜯긴 쿠션',
  'fur': '빠진 털',
  'sock': '양말',
  'plate': '빈 접시',
  'wood': '물어뜯은 나무 조각',
};

/// 아픈 모습 이름
const sickNames = {
  'limp': '다리를 절어요',
  'drag': '뒷다리를 끌어요',
  'stiff': '몸이 뻣뻣해요',
  'cough': '기침을 해요',
  'pant': '심하게 헐떡여요',
  'tremble': '바들바들 떨어요',
  'itch': '계속 긁어요',
  'eye': '눈을 비벼요',
  'mouth': '입을 불편해해요',
  'vomit': '토하려고 해요',
  'lethargic': '축 늘어져 있어요',
  'squat': '자꾸 쉬하러 가요',
};
