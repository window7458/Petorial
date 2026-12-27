/* 검색 로직 (브라우저와 node 공용). 외부 호출 없이 글자 n-gram BM25 + 말뜻 사전으로 찾아요. */
(function (root) {
  'use strict';

  /* 뜻이 거의 없는 말: n-gram 잡음을 줄여요. */
  const STOP = /(우리|저희|강아지|반려견|멍멍이|애기|애가|아이가|얘가|개가|어떡해요?|어떻게|해야\s?(돼|되|해)\S*|괜찮\S*|갑자기|자꾸|계속|너무|조금|요즘|지금|오늘|어제|아까|같아요?|있어요?|없어요?|해요|돼요|되나요|인가요|나요|까요|어요|아요|예요|에요|네요|는데|거려요?|때마다|하고|하면|했어요?|합니다|뭐예요|뭔가요|알려\s?줘\S*)/g;

  /* 사용자 표현 → 청크 가중치. [정규식, {id: 점수}] */
  const C = [
    [/구토|토사물|게워|게우|오바이트|웩|(^|\s|거|물|액|번|을)토(했|해|하|함|를|한|할|가\s|도\s|$|\s)/, { sym_vomit: 9 }],
    [/토.{0,8}피|피(를|가)?.{0,6}토(?!끼)/, { sym_vomit: 14 }],
    [/화상|데였|골절|뼈가?\s?부러|저체온|벌에|벌한테|쏘였|알레르기|(얼굴|눈|입).{0,6}(퉁퉁|부었|부어)|목에\s?(뭐가\s?)?걸|질식|교통\s?사고|차에\s?치|감전|물에\s?빠/, { kb_first_aid_general: 20 }],
    [/설사|묽은\s?(변|똥)|무른\s?(변|똥)|물똥|물\s?같은\s?(변|똥)|(변|똥)이?\s?(묽|무르|물)/, { sym_diarrhea: 10 }],
    [/혈변|피똥|검은\s?(변|똥)|(변|똥|설사).{0,12}피|피.{0,6}(변|똥)/, { sym_blood_stool: 18, sym_diarrhea: 3 }],
    [/(밥|사료|식사|끼니)(을|를|도|은)?.{0,6}(안|잘\s?안|통\s?안|못)\s?먹|입맛|식욕|(밥|사료).{0,6}(거부|남겨|남기)|굶/, { sym_anorexia: 14 }],
    [/물(을|도|은)?\s?(잘\s?|통\s?)?(안|못)\s?(마|먹)/, { sym_not_drinking: 16 }],
    [/물(을|도)?.{0,12}(벌컥|많이\s?(마|먹))|물\s?(많이|엄청)/, { sym_polydipsia: 16 }],
    [/(소변|오줌|쉬)(을|를|이|가)?.{0,8}(안\s?(나|싸)|못\s?(싸|눠|봐|보)|힘들|찔끔|피)|혈뇨|피오줌|소변\s?자세/, { sym_urine_strain: 18 }],
    [/기침|켁켁|컥컥|캑캑|거위/, { sym_cough: 12 }],
    [/역재채기|거꾸로\s?(숨|쉬)|(킁킁|컹컹).{0,10}(숨|들이)|돼지\s?소리/, { sym_reverse_sneeze: 18 }],
    [/숨.{0,6}(못|안|힘|가빠|차|이상|어려)|호흡|헥헥|헐떡|배로\s?숨/, { sym_breathing: 9, sym_heatstroke: 3 }],
    [/경련|발작|거품.{0,6}(물|떨)|눈이?\s?돌아/, { sym_seizure: 18 }],
    [/온몸.{0,8}(떨|뻣뻣)/, { sym_seizure: 10 }],
    [/쓰러(졌|져|짐|지)|못\s?일어|주저앉|의식|기절|실신|축\s?늘어/, { sym_collapse: 13 }],
    [/배(가|는)?.{0,6}(빵빵|부풀|부었|불룩|팽팽)|헛구역|토하려(는데|고).{0,8}(안|못)/, { sym_bloat: 22 }],
    [/(덥|더워|더위|더운|뜨거|여름|땡볕|차\s?안).{0,20}(헐떡|헥헥|비틀|쓰러|침|힘)|(헐떡|헥헥|비틀).{0,20}(덥|더워|더위|뜨거)|열사병|더위\s?먹/, { sym_heatstroke: 24, kb_heat_safety: 8 }],
    [/비틀|휘청/, { sym_heatstroke: 6, sym_collapse: 4 }],
    [/뜨거운\s?(바닥|아스팔트)|아스팔트|(더위|열사병|여름).{0,8}(예방|조심|산책|대비)/, { kb_heat_safety: 22 }],
    [/피가?\s?(나|남|났|흘|안\s?멈)|출혈|상처|다쳤|다침|찢어|베였|물렸|긁혔/, { sym_bleeding: 11 }],
    [/발톱.{0,10}피/, { sym_bleeding: 12, care_nail: 4 }],
    [/절뚝|쩔뚝|절어|절음|다리.{0,10}(절|들고|아파|못\s?(딛|디))|(한|세)\s?발로/, { sym_limp: 18 }],
    [/긁(어|음|는|고|적)|가려|간지|피부.{0,6}(빨|발진)|탈모|털이?\s?빠지/, { sym_itch: 10 }],
    [/귀(를|가|에|에서)?.{0,8}(긁|냄새|빨|귀지|아파)|머리를?\s?(털|흔들)/, { sym_ear: 18 }],
    [/눈곱|충혈|눈(을|이|에)?.{0,8}(못\s?뜨|빨|부|감|비|뿌|아파|이상)/, { sym_eye: 16 }],
    [/기운이?\s?없|무기력|축\s?처|처져|늘어져|힘이?\s?없|잠만/, { sym_lethargy: 12 }],
    [/잇몸|혀(가|랑)?.{0,4}(파|하얗|하얘|창백)/, { sym_gums: 16 }],
    [/입\s?(냄새|에서\s?냄새)|구취/, { sym_bad_breath: 16 }],
    [/혹(이|가|은|\s)|멍울|몽우리|덩어리.{0,6}(만져|생)/, { sym_lump: 16 }],
    [/살이?\s?(빠|빠져)|체중.{0,4}(줄|감소)|말라\s?(가|감)/, { sym_weight_loss: 16 }],
    [/생리|발정/, { sym_heat_cycle: 16 }],
    [/(엉덩이|똥꼬|항문).{0,10}(끌|비비|비벼|핥)|똥꼬\s?스키/, { beh_scoot: 20 }],
    [/(풀|잔디)(을|를|만|도)?\s?(자꾸\s?)?(뜯|먹)/, { beh_grass: 22 }],
    [/우다다|미친\s?(듯|것)|질주|마구\s?뛰/, { beh_zoomies: 20 }],
    [/(발|발바닥|발가락)(을|를|만|이|\s)?.{0,8}(핥|깨물|물어\s?뜯|빨)/, { beh_paw_lick: 18 }],
    [/머리(를|가)?.{0,10}(벽|바닥).{0,8}(대|밀|박|기대)|벽에\s?머리/, { beh_head_press: 26 }],
    [/짖(어|음|는|고|을)/, { beh_bark: 12 }],
    [/분리\s?불안|(혼자|나가|외출|출근).{0,16}(울|짖|하울|긁|부수|낑|불안|난리|오줌)|하울링/, { beh_separation: 18, kb_separation_anxiety: 8 }],
    [/(가구|신발|전선|벽지|리모컨|물건|이불)(을|를|만)?\s?(자꾸\s?)?(물어|씹|뜯|갉)|물어\s?뜯/, { beh_chew: 11 }],
    [/입질|(손|발목|바지)(을|를)?\s?(자꾸\s?)?(물|깨물)/, { beh_bite_play: 17 }],
    [/(밥|사료|장난감|간식|그릇).{0,14}(으르렁|지키|물려)|소유욕/, { beh_resource_guard: 22 }],
    [/으르렁|이빨을?\s?(드러|보)/, { beh_growl: 10, beh_resource_guard: 3 }],
    [/(뛰어|달려)\s?(올라|들)|점프/, { beh_jump: 11 }],
    [/(줄|리드|목줄).{0,8}(당|끌)|산책.{0,10}(당겨|끌려)/, { beh_pull_leash: 17, care_outdoor_law: -4 }],
    [/(아무\s?데|침대|이불|소파|패드\s?(밖|말고)).{0,10}(오줌|쉬|싸|배변|똥)|(배변|오줌)\s?실수/, { beh_potty_accident: 18 }],
    [/(똥|변|응가)(을|를)?\s?(자꾸\s?)?(먹|주워)|식분/, { beh_eat_poop: 24 }],
    [/마운팅|올라타|붕가|허리를?\s?흔/, { beh_mount: 17 }],
    [/(땅|이불|방석|바닥|소파|구석)(을|를)?\s?(자꾸\s?)?(파|긁)/, { beh_dig: 13 }],
    [/꼬리(를)?\s?(쫓|물|잡)|빙빙|빙글/, { beh_tail_chase: 15 }],
    [/(떨어|떨고|떨림|덜덜|부들|바들|떨며|떨면)/, { beh_shaking: 8 }],
    [/숨어|숨고|숨었|(침대|소파)\s?밑|안\s?나와/, { beh_hide: 10 }],
    [/천둥|번개|폭죽|불꽃놀이|청소기|드라이기|(큰\s?)?소리.{0,8}(무서|떨|놀라)/, { beh_noise_fear: 19 }],
    [/멀미|(차|자동차).{0,8}(타|에서).{0,10}(토|침|싫|낑)/, { beh_car_sick: 20 }],
    [/(사람|얼굴|손|저를|나를)(을|를)?\s?(자꾸\s?|계속\s?)?핥/, { beh_lick_people: 15 }],
    [/하품|입술을?\s?핥|코를\s?핥/, { beh_yawn_lip: 15 }],
    [/냄새.{0,6}(만|맡)|산책.{0,10}(안\s?걸|느려)/, { beh_sniff_walk: 14 }],
    [/(사료|밥).{0,10}(몇\s?번|얼마나|양|횟수)|급여량|(몇\s?번).{0,6}(밥|사료)/, { care_puppy_feed: 20 }],
    [/비만|뚱뚱|살(이)?\s?(쪘|쪄|찐)|다이어트/, { care_obesity: 16 }],
    [/배변\s?(훈련|교육|가리)|패드\s?훈련|대소변/, { care_potty_train: 18 }],
    [/켄넬(?!코프)|크레이트|하우스\s?훈련/, { care_crate: 17 }],
    [/사회화|낯가|낯을|다른\s?(개|강아지).{0,8}(무서|싫|친)/, { care_social: 14, kb_socialization: 9 }],
    [/예방\s?접종|백신|접종|광견병|주사/, { care_vaccine: 14, kb_vaccination: 9 }],
    [/심장\s?사상충|사상충|구충|진드기|벼룩|기생충/, { care_parasite: 17 }],
    [/중성화|거세/, { care_neuter: 17 }],
    [/양치|치석|스케일링|(이빨|치아).{0,6}(닦|관리)/, { care_teeth: 16 }],
    [/발톱.{0,8}(깎|길|자르|정리)/, { care_nail: 18 }],
    [/목욕(?!.{0,8}(뛰|우다다|미친))|샴푸|씻(겨|기)/, { care_bath: 13 }],
    [/산책.{0,8}(몇|얼마|시간|횟수|요령)/, { care_walk: 18 }],
    [/노견|노령|나이\s?(든|많|들)|시니어/, { care_senior: 15 }],
    [/입양|데려(왔|온|와)|첫\s?(날|밤)|새\s?가족/, { care_first_days: 12 }],
    [/동물\s?등록|내장\s?칩|마이크로\s?칩|인식표/, { care_registration: 18, kb_korea_law: 5 }],
    [/목줄.{0,8}(길이|법|몇|미터)|입마개|과태료|맹견|배변\s?봉투|법(적|률)/, { care_outdoor_law: 13, kb_korea_law: 10 }],
    [/비용|양육비|병원비|한\s?달에\s?얼마/, { care_cost: 17 }],
    [/견종.{0,8}(추천|고르|선택)|어떤\s?(견종|강아지)|초보.{0,8}(견종|강아지)|아파트에서\s?키우/, { care_choose_breed: 18 }],
    [/응급\s?(상자|키트|대비)|24시.{0,6}병원|응급실/, { care_emergency_prep: 14, kb_first_aid_general: 6 }],
    [/응급\s?처치|심폐|cpr/i, { kb_first_aid_general: 18 }],
    [/여행|비행기|기차|ktx|숙소/i, { care_travel: 16 }],
    [/(몇\s?시간).{0,8}혼자|혼자.{0,8}(몇\s?시간|얼마나|둬도|두어도)/, { care_alone_time: 22 }],
    [/바디\s?랭귀지|몸짓|꼬리(를|가)?\s?(흔|말|내)|기분/, { kb_body_language: 16 }],
    [/(유기|등록)\s?(견|동물)?\s?(통계|몇\s?마리)|통계/, { kb_korea_stats: 18 }]
  ];

  const FOODS = [
    ['toxic_chocolate', /초콜|초코|쪼꼬|카카오|코코아|커피|카페인|에너지\s?(음료|드링크)|녹차/],
    ['toxic_grape', /포도|샤인\s?머스캣|머스캣|거봉/],
    ['toxic_allium', /양파|마늘|쪽파|대파|실파|부추|차이브|(^|\s)파(를|랑|도|\s)(먹|씹|삼|$)?/],
    ['toxic_xylitol', /자일리톨|무설탕|(^|\s)껌|치약/],
    ['toxic_macadamia', /마카다미아/],
    ['toxic_nuts', /아몬드|피칸|호두|견과/],
    ['toxic_alcohol', /(^|\s)술|맥주|소주|와인|막걸리|알코올|이스트|(빵|밀가루)\s?반죽/],
    ['toxic_salt', /소금|짠\s?(음식|거|것)|라면|젓갈|과자|감자칩/],
    ['toxic_raw', /날고기|생고기|날달걀|생달걀|닭\s?뼈|생선\s?(뼈|가시)|뼈다귀|(^|\s)뼈/],
    ['toxic_dairy', /우유|치즈|아이스크림|요거트|요구르트/],
    ['toxic_citrus', /귤|레몬|오렌지|자몽|감귤/],
    ['toxic_coconut', /코코넛/]
  ];
  const PLANTS = [['소철', /소철/], ['진달래·철쭉', /진달래|철쭉/], ['튤립', /튤립/], ['수선화', /수선화/]];

  const ATE = /먹었|먹음|먹어\s?버|먹고\s?(있|나)|삼켰|삼킴|삼켜|삼킨|주워\s?먹|핥았|핥아\s?먹|씹었|씹어|먹은/;
  const ASK_FOOD = /(먹어|먹여|줘|주어|급여해)도\s?(돼|되|될|괜|좋)|먹(여|이)면\s?(안|돼|되)|먹을\s?수\s?있|줘도|먹어도/;
  const SWALLOW_THING = /(장난감|양말|뼈|건전지|배터리|(^|\s)끈|(^|\s)실(을|뭉)|(^|\s)돌(을|멩)|비닐|플라스틱|동전|자석|꼬치|이쑤시개|단추|고무|머리\s?끈|스타킹|속옷|(^|\s)씨(를|앗)|휴지|천\s?조각)/;
  const HARMFUL = /쥐약|살충제|농약|제초제|부동액|담배|니코틴|타이레놀|이부프로펜|진통제|감기약|수면제|사람\s?약|알약|약을\s|락스|세제|살서제|바퀴\s?약/;

  /* 분명한 응급 표현 */
  const EMERGENCY = [
    /경련|발작/, /숨(을|이)?\s?(제대로\s?|잘\s?)?(못|안)\s?(쉬|쉼|쉰)|호흡\s?(곤란|이\s?없|을?\s?안)/,
    /피(를|가)?\s?(섞인\s?)?(토(?!끼)|게워|게우)|(토|구토).{0,8}(피|커피\s?찌꺼기)/,
    /의식(이|을)?\s?(없|잃)|기절|실신/, /쓰러(졌|져|짐)/,
    /잇몸.{0,8}(하얗|하얘|하얀|창백|파랗|파래|파란|회색)|혀.{0,8}(파랗|파래|파란|보라)/,
    /피가?.{0,8}안\s?(멈|멎)|피가?\s?(철철|콸콸)|(멈추지|멎지)\s?않.{0,6}(피|출혈)/,
    /쥐약|부동액|살서제|교통\s?사고|차에\s?(치|부딪)|감전|물에\s?빠|높은\s?(곳|데)에서\s?떨어/,
    /목에\s?(뭐가\s?)?걸(렸|려)|질식/,
    /(소변|오줌)(이|을)?\s?(전혀|아예|하루\s?종일)\s?(안|못)/
  ];

  /* 무엇인지 몰라도 조심해야 하는 말 */
  const SUSPECT = /이상한|안\s?되는|상한|모르는|뭔가|뭘|약|독|버섯|백합|곰팡이|쓰레기/;

  const INFO = /예방|대비|뭐예요|무엇|뭔가요|알려\s?줘|알려\s?주|방법|어떤\s?(게|것)/;
  const DISTRESS = /했|해요|어요|아요|져|졌|나와|못|안\s/;

  function normalize(s) {
    return String(s || '').toLowerCase().replace(/[^0-9a-z가-힣]+/g, ' ').trim();
  }
  function grams(s) {
    const out = [];
    for (const w of normalize(s).replace(STOP, ' ').split(/\s+/)) {
      if (w.length < 2) continue;
      for (const n of [2, 3]) for (let i = 0; i + n <= w.length; i++) out.push(w.slice(i, i + n));
    }
    return out;
  }

  const GENERIC_KW = /^(먹었어요|먹어도 돼요)$/;

  function buildIndex(chunks) {
    const df = new Map();
    const docs = chunks.map((c) => {
      const tf = new Map();
      let len = 0;
      const add = (text, w) => {
        for (const g of grams(text)) { tf.set(g, (tf.get(g) || 0) + w); len += w; }
      };
      const kws = (c.keywords || []).filter((k) => !GENERIC_KW.test(k));
      add(c.title.replace('먹으면 위험한 음식:', ''), 4);
      add(kws.join(' '), 3);
      add(c.text.replace(/^# .*$/m, '').replace(/응급도:.*$/m, ''), 1);
      for (const g of tf.keys()) df.set(g, (df.get(g) || 0) + 1);
      return {
        c, tf, len,
        head: new Set(grams(c.title.replace('먹으면 위험한 음식:', '') + ' ' + kws.join(' '))),
        kws: kws.map((k) => grams(k)).filter((g) => g.length)
      };
    });
    const N = docs.length;
    const avg = docs.reduce((a, d) => a + d.len, 0) / N;
    const idf = (g) => Math.log(1 + (N - (df.get(g) || 0) + 0.5) / ((df.get(g) || 0) + 0.5));
    return { docs, avg, idf, byId: new Map(chunks.map((c) => [c.id, c])) };
  }

  function search(index, question) {
    const q = normalize(question);
    const qg = [...new Set(grams(q))];
    const boost = new Map();
    const add = (id, v) => boost.set(id, (boost.get(id) || 0) + v);

    for (const [re, map] of C) if (re.test(q)) for (const id in map) add(id, map[id]);

    const ate = ATE.test(q) && !/(안|못)\s?먹/.test(q);
    const askFood = !ate && ASK_FOOD.test(q);
    const foods = FOODS.filter(([, re]) => re.test(q)).map(([id]) => id);
    const plant = PLANTS.find(([, re]) => re.test(q));
    const harmful = HARMFUL.test(q);
    const thing = SWALLOW_THING.test(q);
    for (const id of foods) add(id, ate || askFood ? 24 : 14);
    if (plant) add('kb_toxic_plants', 30);
    else if (/식물|화분|화초|알로에|백합|아이비|국화|시클라멘|드라세나|디펜바키아/.test(q)) add('kb_toxic_plants', 16);
    if (harmful && (ate || askFood || /핥|마셨/.test(q))) add('sym_poison', 30);
    if (ate && thing) add('sym_foreign_body', 26);
    /* 무엇을 먹었는지 모르면 '먹으면 안 되는 것' 안내로 보내요. 밥·풀·똥 이야기는 빼요. */
    if (ate && !/(밥|사료|간식|풀|잔디|똥|변)(을|를|은|도)?\s?(먹|주워)/.test(q)) add('sym_poison', foods.length || thing ? 8 : 13);

    const scored = index.docs.map((d) => {
      let bm = 0, headHit = 0;
      for (const g of qg) {
        const f = d.tf.get(g);
        if (f) bm += index.idf(g) * (f * 2.2) / (f + 1.2 * (0.25 + 0.75 * d.len / index.avg));
        if (d.head.has(g)) headHit++;
      }
      let kw = 0;
      for (const k of d.kws) {
        const r = k.filter((g) => qg.includes(g)).length / k.length;
        if (r >= 0.6) kw = Math.max(kw, r * Math.min(k.length, 8));
      }
      const b = boost.get(d.c.id) || 0;
      return {
        chunk: d.c,
        score: b + kw * 1.5 + bm * 0.35,
        /* 본문에만 걸린 것은 '찾았다'고 보지 않아요. */
        sure: b > 0 || kw >= 2.4 || (qg.length > 0 && headHit >= 3 && headHit / qg.length >= 0.5)
      };
    }).sort((a, b) => b.score - a.score);

    let results = scored.filter((r) => r.sure && r.score > 4);
    const emergencyWord = EMERGENCY.some((re) => re.test(q));
    let note = null;

    /* 목록에 없는 먹거리를 "먹어도 돼요?" 하고 물으면 모른다고 말해요. */
    if (askFood && !foods.length && !plant && !harmful &&
        !(results[0] && /^(care_|beh_|kb_)/.test(results[0].chunk.id) && results[0].score > 14)) {
      results = [];
      note = 'unknown_food';
    }
    if (emergencyWord && !results.length) {
      results = [{ chunk: index.byId.get('kb_first_aid_general'), score: 0, sure: true }];
    }

    const top = results[0] ? results[0].chunk : null;
    const plantEaten = !!plant && (ate || /씹|뜯|핥/.test(q));
    const infoOnly = askFood || (INFO.test(q) && !ate && !emergencyWord && !DISTRESS.test(q));
    /* 목록에 없는 음식(바나나 등)을 먹은 경우는 빨간 경고 대신 '확실하지 않아요'라고 말해요. */
    const unknownEaten = !!top && top.id === 'sym_poison' && ate && !foods.length && !harmful && !thing && !plant && !SUSPECT.test(q) &&
      !/초콜|자일/.test(q);
    if (unknownEaten) note = 'unknown_eaten';
    const emergency = emergencyWord || plantEaten || !!(top && top.urgency === 'emergency' && !infoOnly && !unknownEaten);

    let related = results.slice(1).filter((r) => r.score >= results[0].score * 0.25).slice(0, 2).map((r) => r.chunk);
    if (top && top.type === 'toxic_food' && !related.some((c) => c.id === 'sym_poison')) {
      related = [index.byId.get('sym_poison'), ...related].slice(0, 2);
    }
    if (top && related.length < 1 && emergency) related = [index.byId.get('kb_first_aid_general')].filter((c) => c !== top);

    return {
      top, related, emergency, emergencyWord, askFood, infoOnly, note,
      plant: plant ? plant[0] : null,
      ranked: results.map((r) => r.chunk.id)
    };
  }

  const api = { normalize, grams, buildIndex, search };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.PetSearch = api;
})(this);
