"""펫토리얼 상담 챗봇(RAG)용 지식 데이터를 만든다.

사용: python data/scripts/build_chatbot_kb.py
결과: data/kb/chatbot/chunks.jsonl  (한 줄 = 검색 단위 하나)
      data/kb/chatbot/eval_questions.jsonl  (답변 품질 점검용 질문)
- part1(증상), part2(행동), part3(돌봄)는 출처를 참고해 우리 말로 다시 쓴 일반 정보다. 수의사 검토 전이다.
- data/kb/*.json (독성 음식, 응급처치, 바디랭귀지 등)도 같이 넣는다.
"""
import json, re, pathlib, sys
HERE = pathlib.Path(__file__).resolve().parent
KB = HERE.parent / "kb"; OUT = KB / "chatbot"
sys.path.insert(0, str(HERE))
from build_chatbot_kb_part1 import SYMPTOMS
from build_chatbot_kb_part2 import BEHAVIORS
from build_chatbot_kb_part3 import CARE

SRC = {
 "pdsa_vomit": ("PDSA - Vomiting in dogs (leaflet)", "https://www.pdsa.org.uk/media/5774/phh_dog_s_vomiting-in-dogs.pdf"),
 "pdsa_symptoms": ("PDSA - Your pet's symptoms", "https://pdsa.org.uk/pet-help-and-advice/your-pets-symptoms"),
 "pdsa_behav": ("PDSA - Dealing with unwanted behaviour in dogs", "https://pdsa.org.uk/pet-help-and-advice/looking-after-your-pet/puppies-dogs/bad-behaviour"),
 "pdsa_firstaid": ("PDSA - First aid for pets", "https://www.pdsa.org.uk/pet-help-and-advice/looking-after-your-pet/all-pets/first-aid-for-pets"),
 "akc_tummy": ("AKC - Tummy troubles: when dog vomiting requires veterinary care", "https://www.akc.org/expert-advice/health/tummy-troubles-dog-vomiting-require-veterinary-care/"),
 "akc_call_vet": ("AKC - Should I call my dog's vet?", "https://www.akc.org/expert-advice/health/should-i-call-my-dogs-vet/"),
 "akc_scoot": ("AKC - Why is my dog scooting?", "https://www.akc.org/expert-advice/health/why-is-my-dog-scooting/"),
 "akc_body": ("AKC - How to read dog body language", "https://www.akc.org/expert-advice/training/how-to-read-dog-body-language/"),
 "akc_weird": ("일반 수의 상식 (공식 출처 보강 필요)", None),
 "hills_gastro": ("Hill's - Gastroenteritis in dogs", "https://www.hillspet.com/dog-care/healthcare/gastroenteritis-in-dogs"),
 "dailyvet_13": ("데일리벳 - 반드시 동물병원에 가야 하는 13가지 응급상황 (AVMA 기준 소개)", "https://www.dailyvet.co.kr/news/practice/companion-animal/37495"),
 "merck_emerg": ("Merck Veterinary Manual (Pet Owner) - Emergency care for dogs and cats", "https://www.merckvetmanual.com/special-pet-topics/emergencies/emergency-care-for-dogs-and-cats"),
 "merck_signs": ("Merck Veterinary Manual (Pet Owner) - Dog owners", "https://www.merckvetmanual.com/dog-owners"),
 "merck_care": ("Merck Veterinary Manual (Pet Owner) - Routine care of dogs", "https://www.merckvetmanual.com/dog-owners/routine-care-and-breeding-of-dogs"),
 "kennelclub_emerg": ("The Kennel Club - Canine emergencies", "https://www.thekennelclub.org.uk/health/for-owners/canine-emergencies/"),
 "aspca_toxic": ("ASPCA - People foods to avoid feeding your pets", "https://www.aspca.org/pet-care/animal-poison-control/people-foods-avoid-feeding-your-pets"),
 "rspca_heat": ("RSPCA - Heatstroke in dogs", "https://www.rspca.org.uk/adviceandwelfare/pets/dogs/health/heatstroke"),
 "bluecross_behav": ("Blue Cross - What to do if your dog has a behaviour problem", "https://www.bluecross.org.uk/pet-advice/what-to-do-if-your-dog-has-a-behaviour-problem"),
 "bluecross_chew": ("Blue Cross - Chewing and how to control it", "https://www.bluecross.org.uk/sites/default/files/d8/downloads/D19_chewing_and_how_to_control_it.pdf"),
 "dogstrust_sep": ("Dogs Trust - Separation anxiety in dogs", "https://www.dogstrust.org.uk/dog-advice/training/unwanted-behaviours/separation-anxiety"),
 "avsab_social": ("AVSAB - Position statements (puppy socialization, humane training)", "https://avsab.org/resources/position-statements/"),
 "wsava_vac": ("WSAVA 2024 vaccination guidelines", "https://wsava.org/global-guidelines/vaccination-guidelines/"),
 "korea_law": ("찾기쉬운 생활법령정보 - 반려견 외출 시 안전조치", "https://www.easylaw.go.kr/CSA/template/hwp/csm/1809/2-2-1-4/parsed/content.view.html"),
 "cost_survey": ("2025년 반려동물 양육현황조사 (경향신문 2026-02-12)", "https://www.khan.co.kr/article/202602121457001"),
 "vet_fee_survey": ("농림축산식품부 - 2025년 전국 동물병원 진료비 현황조사", "https://www.mafra.go.kr/bbs/home/792/576236/artclView.do"),
 "korea_stats": ("농림축산식품부 - 2024년 반려동물 보호·복지 실태조사", "https://www.mafra.go.kr/bbs/home/792/574273/artclView.do"),
}
URG = {"emergency": "응급: 지금 바로 동물병원(야간에는 24시 병원)", "today": "오늘 안에 진료 권장", "soon": "2~3일 안에 진료 권장", "watch": "집에서 관찰 가능 (아래 병원 기준 확인)"}

def srcs(keys): return [{"title": SRC[k][0], "url": SRC[k][1]} for k in keys]
def bullets(t, xs): return f"{t}\n" + "\n".join(f"- {x}" for x in xs) if xs else ""

def triage_chunk(kind, row):
    i, title, kw, urg, summ, causes, do, dont, vet, sk = row
    text = "\n\n".join(x for x in [f"# {title}", f"응급도: {URG[urg]}", summ, bullets("가능한 원인", causes), bullets("지금 할 일", do), bullets("하지 말 것", dont), bullets("이럴 땐 병원", vet)] if x)
    return {"id": i, "type": kind, "title": title, "keywords": kw, "urgency": urg, "text": text,
            "causes": causes, "do": do, "dont": dont, "see_vet_if": vet, "sources": srcs(sk), "needs_vet_review": True, "lang": "ko", "species": "dog"}

def care_chunk(row):
    i, title, kw, cat, lines, sk = row
    return {"id": i, "type": "care", "category": cat, "title": title, "keywords": kw, "urgency": None,
            "text": f"# {title}\n\n" + "\n".join(f"- {l}" for l in lines), "sources": srcs(sk), "needs_vet_review": cat in ("health", "nutrition"), "lang": "ko", "species": "dog"}

def flat(v, depth=0):
    if isinstance(v, dict): return "\n".join(f"{k}: {flat(x, depth+1)}" if not isinstance(x, (dict, list)) else f"{k}:\n{flat(x, depth+1)}" for k, x in v.items())
    if isinstance(v, list): return "\n".join("- " + flat(x, depth+1).replace("\n", " / ") for x in v)
    return str(v)

def kb_chunks():
    out = []
    for f in sorted(KB.glob("*.json")):
        d = json.loads(f.read_text(encoding="utf-8"))
        s = [{"title": x.get("title"), "url": x.get("url")} for x in d.get("sources", [])]
        body = {k: v for k, v in d.items() if k not in ("sources", "disclaimer", "topic", "todo")}
        if f.stem == "toxic_foods":
            for it in d["items"]:
                nm = it.get("name") or it.get("id")
                kw = list(dict.fromkeys([nm] + list(it.get("aliases", [])) + ["먹었어요", "먹어도 돼요"]))
                urg = "emergency" if it.get("risk") == "high" else "today"
                out.append({"id": f"toxic_{it.get('id', len(out))}", "type": "toxic_food", "title": f"먹으면 위험한 음식: {nm}", "keywords": kw,
                            "urgency": urg, "text": f"# 먹으면 위험한 음식: {nm}\n\n응급도: {URG[urg]}\n\n{flat({k: v for k, v in it.items() if k not in ('id',)})}\n\n{d.get('emergency_tip','')}", "sources": s, "needs_vet_review": True, "lang": "ko", "species": "dog"})
            continue
        out.append({"id": f"kb_{f.stem}", "type": "reference", "title": d.get("topic", f.stem), "keywords": [], "urgency": None,
                    "text": f"# {d.get('topic', f.stem)}\n\n{flat(body)}", "disclaimer": d.get("disclaimer"), "sources": s, "needs_vet_review": True, "lang": "ko", "species": "dog"})
    return out

EVAL = [
 ("강아지가 초콜릿을 먹었어요 어떡해요", "emergency"), ("밤에 갑자기 온몸을 떨면서 쓰러졌어요", "emergency"),
 ("리트리버가 밥 먹고 뛰더니 배가 빵빵하고 토하려는데 안 나와요", "emergency"), ("한 번 노란 거 토했는데 지금은 잘 놀아요", "watch"),
 ("설사를 하루 종일 하고 피가 섞여 나와요", "today"), ("엉덩이를 바닥에 계속 끌어요", "soon"),
 ("풀을 뜯어 먹어요 괜찮아요?", "watch"), ("목욕하고 나면 미친 듯이 뛰어다녀요", "watch"),
 ("혼자 두고 나가면 계속 울고 문을 긁어요", "soon"), ("머리를 벽에 대고 가만히 있어요", "emergency"),
 ("잇몸이 하얘요", "emergency"), ("코로 킁킁 거꾸로 숨쉬는 소리를 내요", "watch"),
 ("밥그릇 근처에 가면 으르렁거려요", "soon"), ("하루에 사료 몇 번 줘야 돼요?", None),
 ("발톱에서 피가 나요", "today"), ("산책하고 왔는데 헐떡이고 비틀거려요 너무 더웠어요", "emergency"),
 ("소변 자세만 하고 오줌이 안 나와요", "today"), ("동물등록 꼭 해야 해요?", None),
 ("천둥 칠 때마다 숨어서 떨어요", "watch"), ("다리를 한쪽 들고 걸어요", "soon"),
]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    chunks = [triage_chunk("symptom", r) for r in SYMPTOMS] + [triage_chunk("behavior", r) for r in BEHAVIORS] + [care_chunk(r) for r in CARE] + kb_chunks()
    ids = [c["id"] for c in chunks]; assert len(ids) == len(set(ids)), "id 중복"
    with open(OUT / "chunks.jsonl", "w", encoding="utf-8") as f:
        for c in chunks: f.write(json.dumps(c, ensure_ascii=False) + "\n")
    with open(OUT / "eval_questions.jsonl", "w", encoding="utf-8") as f:
        for q, u in EVAL: f.write(json.dumps({"question": q, "expected_urgency": u}, ensure_ascii=False) + "\n")
    from collections import Counter
    print(len(chunks), "chunks", dict(Counter(c["type"] for c in chunks)))

if __name__ == "__main__":
    main()
