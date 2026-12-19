# 펫토리얼 데이터

앱과 반려견 상담 챗봇이 쓰는 데이터예요. **미리 모아서 우리 DB(Firestore)에 넣고, 앱은 우리 DB만 읽는다**는 방침이에요.
모든 파일은 JSON(챗봇 자료는 JSONL)이고, 파일 안에도 `source`(또는 `sources`)와 받은 날짜를 적어 두었어요.

> **원칙**
> - 공공데이터와 사실(수치, 목록)만 그대로 저장해요.
> - 남이 쓴 글·영상은 본문을 복사하지 않고 제목·링크만 저장해요.
> - 건강·응급 정보는 공식 출처를 보고 우리 말로 다시 썼어요. 항목마다 출처를 달았고, 출시 전 수의사 감수가 필요해요(`needs_vet_review`).
> - 개인정보(담당자·신고자 이름, 개인 휴대폰 번호)는 저장하지 않아요.
> - 라이선스가 불분명하거나 검증되지 않은 자료는 넣지 않아요. 아래 "넣지 않은 것" 참고.

## 1. 공공데이터 (`public/`)

| 파일 | 데이터 이름 | 내용 | 출처 · 이용 조건 | 앱에서 쓰는 곳 |
|---|---|---|---|---|
| `hospitals.json` | 동물병원 | 영업 중인 5,512곳. 이름, 도로명·지번 주소, 전화, 위경도. 이름에 '24시'가 들어간 192곳 표시 | 행정안전부 [지방행정 인허가 데이터(LOCALDATA)](https://www.localdata.go.kr) · 공공데이터포털 [동물병원](https://www.data.go.kr/data/15045050/fileData.do). 이용허락 제한 없음 | 챗봇 응급 답변 → 가까운 병원 지도·전화, 실전 모드 병원 찾기 |
| `pharmacies.json` | 동물약국 | 13,824곳, 같은 항목 | 같은 출처 | 주변 시설 찾기 |
| `grooming.json` | 동물미용업 | 11,343곳 | 같은 출처 | 주변 시설 찾기, 미용 주기 알림과 연결 |
| `boarding.json` | 동물위탁관리업 | 6,051곳 (호텔·유치원) | 같은 출처 | 혼자 두기 어려울 때 대안 안내 |
| `pet_taxi.json` | 동물운송업 | 2,402곳 (펫택시) | 같은 출처 | 병원 이동 수단 안내 |
| `funeral.json` | 동물장묘업 | 89곳 | 같은 출처 | 노령견 단계 가이드 |
| `registration_by_region.json` | 행정구역별 반려동물 등록 수 | 252개 시군구의 개·고양이 등록 수 (2022-12-31 기준) | 농림축산검역본부, 공공데이터포털 파일데이터 | 준비 탭 통계, 동물등록 안내 |
| `pet_friendly_places.json` | 반려동물 출입 가능 문화·여가 시설 | 996곳. 이름, 분류, 주소, 위경도, 주차 여부 (2022-11 기준) | 한국문화정보원 전국 문화·여가 활동 시설 데이터, 공공데이터포털. 출입 가능(Y)만 골라 중복 제거 | 산책·나들이 추천 |
| `shelters.json` | 동물보호센터 | 881곳. 보호소 이름, 시도·시군구 | 농림축산검역본부 구조동물 조회 서비스(보호소), 공공데이터포털 Open API | 입양 전 모드 "입양처 찾기" |
| `dog_kind_codes.json` | 품종 코드 | 206개 품종 코드와 이름 | 같은 서비스(품종) | 구조견 검색 필터, 견종 이름 맞추기 |

- 좌표는 EPSG:5174를 위경도(WGS84)로 바꿨어요. 폐업한 곳은 뺐어요.
- 업체 전화번호 중 개인 휴대폰(010 등)으로 보이는 번호는 저장하지 않아요. 지금 데이터에는 해당하는 번호가 없었어요.
- 보호소 API에서 담당자 이름·연락처 필드(`careOwnerNm`, `chargeNm`, `officetel`, `divisionNm`)는 뺐어요.

## 2. 견종 (`breeds.json`)

| 데이터 이름 | 내용 | 출처 · 라이선스 | 앱에서 쓰는 곳 |
|---|---|---|---|
| 견종 정보 284종 | 영어·한국어 이름, 키, 몸무게, 수명, 미용, 털 빠짐, 활동량, 훈련 난이도, 성격(영어 단어), AKC 그룹, 원산지, 위키백과 링크 | 수치: [akcdata](https://github.com/tmfilho/akcdata) (MIT, AKC 견종 정보에서 추출). 이름·원산지: [Wikidata](https://www.wikidata.org) (CC0). 위키백과는 **링크만** 저장 | 온보딩 견종 추천, 준비 탭 비용·관리 안내, 챗봇이 견종 특성을 참고 |

## 3. 돌봄 지식 (`kb/`)

모든 파일에 `disclaimer`(진단 아님, 병원 연락)와 `sources`가 들어 있어요.

| 파일 | 데이터 이름 | 내용 | 출처 | 앱에서 쓰는 곳 |
|---|---|---|---|---|
| `toxic_foods.json` | 위험한 음식 | 12종: 원인 성분, 증상, 위험도, 한국 음식 속 별칭 | [ASPCA](https://www.aspca.org/pet-care/animal-poison-control/people-foods-avoid-feeding-your-pets) | 챗봇 "이거 먹었어요" 답변, 체험 퀴즈 |
| `toxic_plants.json` | 위험한 식물·안전한 식물 | ASPCA 개별 페이지·ASPCA 기사로 확인한 독성 식물 21종(성분, 증상, 위험도), 독성 없는 식물 5종, 아직 확인 못 한 이름 목록 | [ASPCA 식물 목록](https://www.aspca.org/pet-care/animal-poison-control/toxic-and-non-toxic-plants), [ASPCA 기사 2025-10-13](https://www.aspca.org/news/these-houseplants-can-cause-trouble-your-pets) | 우리 집 사진 점검(화분), 챗봇, 입양 준비 체크리스트 |
| `toy_safety.json` | 장난감 안전 기준 | 크기(입보다 큰 공, 숨구멍), 재질(너무 딱딱·무른 것, 테니스공, 삑삑이, 로프, 익힌 뼈), 습관(공 하나씩, 점검, 휴식), 놀이 종류, 바로 병원 갈 증상 | [PDSA](https://www.pdsa.org.uk/what-we-do/blog/how-to-choose-a-safe-ball-for-your-dog), [AKC](https://www.akc.org/expert-advice/advice/are-tennis-balls-safe-for-dogs/), [텍사스A&M 수의대](https://vetmed.tamu.edu/news/pet-talk/pet-toy-dangers/) | 용품 점검(장난감), 노는 법 안내 |
| `supplement_limits.json` | 영양제 점검 기준 | 완전사료 1000 kcal당 성견·성장기 최소량과 최대량(비타민 A·D·E, 칼슘, 인, Ca:P, 나트륨, 구리, 요오드, 철, 아연, 셀레늄, EPA+DHA), 점검 문구 | [FEDIAF Nutritional Guidelines 2025](https://europeanpetfood.org/self-regulation/nutritional-guidelines/) 표 III-3a·3b, [NASC](https://nasc.cc/) | 용품 점검(영양제 겹침), 수제 간식 염분 안내 |
| `vaccination.json` | 예방접종 | 필수·비필수 백신, 퍼피 접종 간격, 16주 이후 마지막 접종, 26주 추가 접종 | [WSAVA 2024 가이드라인](https://wsava.org/global-guidelines/vaccination-guidelines/) | 실전 모드 접종 일정·알림 |
| `socialization.json` | 퍼피 사회화 | 사회화 시기(생후 3개월), 퍼피 교실 시작 조건, 활동 목록 | [AVSAB 입장문](https://avsab.org/resources/position-statements/) | 로드맵 "입양 직후" 단계 |
| `body_language.json` | 바디랭귀지 | 신호 20개와 의미, 기분 분류(good·caution·stress·danger) | [AKC](https://www.akc.org/expert-advice/training/how-to-read-dog-body-language/) | 체험 탭 "바디랭귀지 퀴즈" |
| `separation_anxiety.json` | 분리불안 | 신호, 해야 할 것·하지 말 것 | [Dogs Trust](https://www.dogstrust.org.uk/dog-advice/training/unwanted-behaviours/separation-anxiety), AVSAB | 시뮬레이션 돌발 이벤트, 챗봇 |
| `heat_safety.json` | 열사병·여름 산책 | 열사병 신호·응급처치, 뜨거운 바닥 5초 테스트, 고위험 견종 | [RSPCA 열사병](https://www.rspca.org.uk/adviceandwelfare/pets/dogs/health/heatstroke), [RSPCA 여름](https://www.rspca.org.uk/adviceandwelfare/seasonal/summer/dogs) | 산책 점수, 폭염 알림 |
| `first_aid_general.json` | 응급처치 기본 | 응급 상황 기본 순서, 상황 목록, 구급함 | [PDSA](https://www.pdsa.org.uk/pet-help-and-advice/looking-after-your-pet/all-pets/first-aid-for-pets) | 체험 탭 "응급 상황 연습", 챗봇 |
| `korea_law.json` | 반려견 관련 법 | 동물등록, 목줄 2m, 인식표, 배설물, 맹견 5종, 과태료 | [찾기쉬운 생활법령](https://www.easylaw.go.kr/CSA/template/hwp/csm/1809/2-2-1-4/parsed/content.view.html), [서울시](https://news.seoul.go.kr/env/archives/524141). `needs_check: true`는 법제처 원문 재확인 필요 | 준비 탭, 산책 가이드 |
| `korea_stats.json` | 국내 반려동물 통계 | 2024 등록 수, 유기동물 구조 수, 보호센터 수, 위반 적발 | [농림축산식품부 2025-05-27 보도자료](https://www.mafra.go.kr/bbs/home/792/574273/artclView.do) | 온보딩·준비 탭 안내 문구 |

## 4. 챗봇 자료 (`kb/chatbot/`)

| 파일 | 내용 | 출처 | 쓰는 곳 |
|---|---|---|---|
| `chunks.jsonl` | 검색 단위 94개: 증상 27, 행동 25, 돌봄 가이드 21, 위험한 음식 12, 위 `kb/` 요약 9. 항목마다 응급도(`emergency·today·soon·watch`)와 사용자 표현 키워드 | PDSA, AKC, Merck 수의 매뉴얼, Blue Cross, Dogs Trust, RSPCA, ASPCA, WSAVA, AVSAB를 참고해 **우리 말로 다시 쓴 일반 정보**. 항목마다 `sources` | 상담 챗봇 검색(RAG) |
| `SYSTEM_PROMPT.md` | 챗봇 안전 규칙과 답변 형식 초안 | 팀 작성 | 챗봇 |
| `eval_questions.jsonl` | 점검용 질문 20개와 기대 응급도 | 팀 작성 | 챗봇 품질 점검 |

자세한 사용법은 [`kb/chatbot/README.md`](kb/chatbot/README.md)에 있어요. `akc_weird` 항목(풀 먹기, 우다다 등)은 아직 공식 출처를 못 붙여서 보강이 필요해요.

## 5. 영상 링크 (`videos/`)

| 파일 | 내용 | 출처 | 쓰는 곳 |
|---|---|---|---|
| `channels.json` | 팀이 믿을 만하다고 정한 유튜브 채널 목록 | 팀 작성 | 가이드 탭 |
| `videos.json` | 위 채널의 최신 영상 제목·링크·썸네일 주소 (영상 자체는 저장 안 함) | 유튜브 공식 RSS | 가이드 탭에서 유튜브 임베드로 재생 |

## 6. 넣지 않은 것과 이유

| 자료 | 이유 | 대신 |
|---|---|---|
| 구조동물 목록 스냅샷 (보호 중인 개 1,891마리) | 발견 장소 자유 서술, 사진 링크가 있고 매일 바뀜 | 앱이 API를 직접 부르거나 서버에서 주기적으로 받기 (`fetch_public_api.py rescue`) |
| 동물등록 분실신고 파일 | 신고자 정보 포함 | 넣지 않음 |
| 위키백과 요약 본문 | CC BY-SA라 같은 조건으로 공개해야 함 | 문서 링크만 |
| AI가 쓴 견종별 질병·키우기 팁 초안 | 검증되지 않음 | 아래 검증된 출처로 대체 예정 |
| OFA 견종별 검사 통계 | "허락 없는 공개 재사용 금지" 명시 | 사용 안 함 |
| OMIA 유전 질환 DB 원본 | 무료·인용 요청만 있고 재배포 조건이 명시되지 않음 | 팀 내부에서만 확인, 앱 반영 전 OMIA에 문의 |
| 받은 원본 CSV | 용량이 크고 변환본으로 충분 | 변환 스크립트만 올림 |

## 7. 다음에 넣을 검증된 견종 건강 자료 (조사만 끝남)

| 출처 | 내용 | 이용 조건 | 쓸 곳 |
|---|---|---|---|
| [VetCompass (영국 왕립수의대)](https://www.rvc.ac.uk/vetcompass) | 영국 동물병원 진료 기록 기반 견종별 질환 위험도 논문 (예: [프렌치불도그](https://pmc.ncbi.nlm.nih.gov/articles/PMC8675495), [래브라도](https://pmc.ncbi.nlm.nih.gov/articles/PMC8280121), [저먼셰퍼드](https://pmc.ncbi.nlm.nih.gov/articles/PMC5532765)) | 공개 논문(대부분 CC BY), 인용 표시 | 견종별 "잘 걸리는 병"과 수치 |
| [OMIA (시드니대)](https://omia.org) | 견종별 유전 질환과 원인 유전자 | 인용 요청, 재배포 조건은 문의 필요 | 유전병 검사 결과 기록, 입양 전 체크리스트 |
| [UFAW 유전 복지 문제](https://www.ufaw.org.uk/dogs/dogs) | 54개 견종의 유전 질환 설명 | 글 저작권 있음 | 견종별 "더 알아보기" 링크 |

## 다시 받기

```bash
python data/scripts/build_breeds.py          # 견종 (키 없음, 3~5분)
python data/scripts/fetch_youtube_rss.py     # 채널 최신 영상 (키 없음)
python data/scripts/build_chatbot_kb.py      # 챗봇 자료 다시 만들기

# 키는 환경변수로만 넘기고 저장소에 올리지 않아요.
DATA_GO_KR_KEY=... python data/scripts/fetch_public_api.py rescue shelters kinds pettour
NAVER_CLIENT_ID=... NAVER_CLIENT_SECRET=... python data/scripts/fetch_blog_links.py

# 사람이 받은 CSV 변환
python data/scripts/import_hospitals.py <CSV> <이름>
python data/scripts/import_datagokr_files.py <폴더>
```

## 아직 못 받은 것

| 데이터 | 막힌 이유 | 할 일 |
|---|---|---|
| 반려견 동반 여행지·식당·숙소 | 한국관광공사 API가 아직 403 | [반려동물 동반여행 서비스](https://www.data.go.kr/data/15135102/openapi.do) 활용신청 상태 확인 |
| 주제별 유튜브 영상 검색 | RSS는 채널별 최신 15개만 나옴 | YouTube Data API 키 |
| 블로그 링크 | 네이버 검색 API 키 필요 | developers.naver.com 등록 |
| 진료 시간·24시 응급 여부 | 공공데이터에 없음 (이름의 '24시'로만 추정) | 카카오 로컬 API 또는 병원별 확인 |
| 2025 실태조사 (월 양육비 등) | 원문 접근 불가 | 보고서 PDF 확보 |
