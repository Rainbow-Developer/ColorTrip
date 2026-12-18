"""TourAPI 법정동 코드 — 충북 11개 시·군.

TourAPI(KorService2)가 법정동 코드 체계로 전환되면서 areaBasedList2를
areaCode/sigunguCode로 조회하면 지역당 몇 건만 반환된다(2026-12-18 실호출: 단양 유형별 0~4건).
lDongRegnCd/lDongSignguCd로 조회해야 전체 관광지가 나온다(단양 유형별 5~64건).

청주시(110)는 시 코드로 조회하면 0건이라 구 코드 4개로 나눠 조회한다.
코드 출처: ldongCode2?lDongRegnCd=43 (2026-12-18 조회).
"""

from collections.abc import Mapping

CHUNGBUK_LDONG_REGN_CD = "43"

# regions.slug → lDongSignguCd 목록
LDONG_SIGNGU_CODES: Mapping[str, tuple[str, ...]] = {
    "cheongju": ("111", "112", "113", "114"),
    "chungju": ("130",),
    "jecheon": ("150",),
    "boeun": ("720",),
    "okcheon": ("730",),
    "yeongdong": ("740",),
    "jeungpyeong": ("745",),
    "jincheon": ("750",),
    "goesan": ("760",),
    "eumseong": ("770",),
    "danyang": ("800",),
}
