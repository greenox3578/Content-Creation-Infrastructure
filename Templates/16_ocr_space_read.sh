#!/usr/bin/env bash
# ============================================================
# قالب — قراءة صورة مطبوعة (فاتورة / جدول / ملصق / إيصال) بـ OCR.space
# بيرجّع النص، ولو isTable=true بيرجّع الجدول Markdown. HTTP واحد، مفيش SDK ولا تثبيت.
# القالب ده مش متجرّب على كل بيئة.
#
# المتطلبات: curl + jq + (ImageMagick أو ffmpeg) لتصغير الصور اللي فوق 1 ميجا
# المفتاح: من الخزنة باسم «OCR.space API key» (حقل password) — ما يتكتبش في الملف ولا في الريبو.
#   بدائل للمفتاح: متغير OCR_SPACE_API_KEY، أو مسار ملف فيه المفتاح في OCR_SPACE_KEY_FILE.
#
# الاستخدام:
#   bash 16_ocr_space_read.sh invoice.jpg          # Engine 2 — مطبوع نضيف (25,000 طلب/شهر)
#   bash 16_ocr_space_read.sh invoice.jpg 3        # Engine 3 — جداول وفواتير (1,000 طلب/شهر)
#   bash 16_ocr_space_read.sh https://example.com/invoice.jpg 3    # صورة باللينك
#
# ملاحظات:
#   - حد الملف في الخطة المجانية 1 ميجا، والقالب بيصغّر الصورة تلقائيًا قبل النداء ويقول إنه صغّرها.
#   - المفتاح بيتقرا في ملف مؤقت بصلاحيات 0600 جوه مجلد 700، ويتمسح في النهاية مهما حصل (trap).
#   - النص بيروح على stdout، والملاحظات والتحذير على stderr — فتقدر تعمل `... > out.md`.
#   - كل رقم مقروء من صورة «غير مؤكد» لحد المطابقة (R70)، والتحذير بيطلع في آخر كل تشغيل.
# ============================================================
set -euo pipefail

usage() {
  cat >&2 <<'U'
الاستخدام: bash 16_ocr_space_read.sh <صورة-أو-لينك> [المحرك]
  المحرك: 2 = الافتراضي، للمطبوع النضيف (25,000 طلب/شهر مجانًا)
          3 = للجداول والفواتير، بيرجّع جدول Markdown (1,000 طلب/شهر مجانًا)
U
}

IMG="${1:-}"
[ -n "$IMG" ] || { usage; exit 64; }
ENGINE="${2:-2}"
case "$ENGINE" in
  2|3) ;;
  *) echo "المحرك لازم يكون 2 أو 3 (جاي: $ENGINE)" >&2; usage; exit 64 ;;
esac

LIMIT=1048576   # 1 ميجا — حد الخطة المجانية
ENDPOINT_FILE="https://api.ocr.space/parse/image"
ENDPOINT_URL="https://api.ocr.space/parse/imageurl"

WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/ocrspace.XXXXXX")"
chmod 700 "$WORKDIR"
KEY_FILE="$WORKDIR/apikey"
CURL_CONF="$WORKDIR/curl.conf"
VAULT_KEY_FILE=""
SEND_FILE=""
BODY="$WORKDIR/response.json"

cleanup() {
  rc=$?
  for f in "$KEY_FILE" "$CURL_CONF" "$VAULT_KEY_FILE" "$BODY"; do
    if [ -n "$f" ]; then rm -f -- "$f" 2>/dev/null || true; fi
  done
  rm -rf -- "$WORKDIR" 2>/dev/null || true
  exit "$rc"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

human() {
  awk -v b="$1" 'BEGIN { if (b >= 1048576) printf "%.1f ميجا", b/1048576; else printf "%d كيلو", int(b/1024) }'
}

mime_of() {
  case "$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')" in
    *.jpg|*.jpeg) echo image/jpeg ;;
    *.png)        echo image/png ;;
    *.webp)       echo image/webp ;;
    *.bmp)        echo image/bmp ;;
    *.tif|*.tiff) echo image/tiff ;;
    *.pdf)        echo application/pdf ;;
    *)            echo application/octet-stream ;;
  esac
}

# ---------- ١) المفتاح: خزنة → ملف مؤقت 0600 ----------
if [ -n "${OCR_SPACE_API_KEY:-}" ]; then
  KEY="$OCR_SPACE_API_KEY"
elif [ -n "${OCR_SPACE_KEY_FILE:-}" ]; then
  [ -r "$OCR_SPACE_KEY_FILE" ] || { echo "ملف المفتاح مش مقروء: $OCR_SPACE_KEY_FILE" >&2; exit 1; }
  KEY="$(cat "$OCR_SPACE_KEY_FILE")"
else
  if ! command -v tools >/dev/null 2>&1; then
    echo "مفيش مفتاح. عرّف OCR_SPACE_API_KEY أو OCR_SPACE_KEY_FILE، أو شغّل الأمر من بيئة فيها الخزنة (tools vault)." >&2
    exit 1
  fi
  VAULT_JSON="$(tools vault write-file --name 'OCR.space API key' --key password \
                  --return-channel none --json 2>"$WORKDIR/vault.err" || true)"
  VAULT_KEY_FILE="$(printf '%s' "$VAULT_JSON" | jq -r '.path // empty' 2>/dev/null || true)"
  if [ -z "$VAULT_KEY_FILE" ] || [ ! -r "$VAULT_KEY_FILE" ]; then
    VAULT_KEY_FILE=""
    APPROVAL="$(printf '%s' "$VAULT_JSON" | jq -r '.approval_url // empty' 2>/dev/null || true)"
    echo "الخزنة مارجّعتش المفتاح «OCR.space API key»." >&2
    if [ -s "$WORKDIR/vault.err" ]; then
      echo "رد الخزنة: $(head -c 400 "$WORKDIR/vault.err")" >&2
    fi
    if [ -n "$APPROVAL" ]; then
      echo "افتح اللينك ده للسماح باستخدام المفتاح في الساندبوكس: $APPROVAL" >&2
    fi
    exit 2
  fi
  KEY="$(cat "$VAULT_KEY_FILE")"
fi
[ -n "${KEY// /}" ] || { echo "المفتاح فاضي — راجع «OCR.space API key» في الخزنة." >&2; exit 1; }

# المفتاح في ملفين 0600 جوه مجلد 700: واحد للقراءة، وواحد كإعداد curl
# عشان المفتاح ما يظهرش في قائمة العمليات (argv).
( umask 077
  printf '%s' "$KEY" > "$KEY_FILE"
  printf 'header = "apikey: %s"\n' "$KEY" > "$CURL_CONF"
)
unset KEY
if [ "${OCR_SPACE_DEBUG:-0}" = "1" ]; then
  echo "debug: صلاحيات ملف المفتاح = $(stat -c '%a' "$KEY_FILE" 2>/dev/null || stat -f '%Lp' "$KEY_FILE")" >&2
fi

# ---------- ٢) الحجم: تصغير تلقائي لو فوق 1 ميجا ----------
downscale() {  # $1 = مدخل، $2 = مخرج، $3 = أطول ضلع، $4 = جودة JPEG
  if command -v magick >/dev/null 2>&1; then
    magick "$1" -auto-orient -resize "${3}x${3}>" -quality "$4" "$2"
  elif command -v convert >/dev/null 2>&1; then
    convert "$1" -auto-orient -resize "${3}x${3}>" -quality "$4" "$2"
  elif command -v ffmpeg >/dev/null 2>&1; then
    ffmpeg -y -loglevel error -i "$1" -vf "scale='min(${3},iw)':-2" -q:v 4 "$2"
  else
    return 1
  fi
}

IS_URL=0
case "$IMG" in
  http://*|https://*) IS_URL=1 ;;
esac

if [ "$IS_URL" = "1" ]; then
  echo "المصدر: لينك ($IMG)" >&2
  echo "ملاحظة: الصورة باللينك ما بنقدرش نقيس حجمها — لو أكبر من 1 ميجا الخدمة هترفضها، نزّلها وصغّرها الأول." >&2
else
  [ -r "$IMG" ] || { echo "الملف مش موجود أو مش مقروء: $IMG" >&2; exit 1; }
  SEND_FILE="$IMG"
  SIZE="$(wc -c < "$IMG" | tr -d ' ')"
  if [ "$SIZE" -gt "$LIMIT" ]; then
    OUT="$WORKDIR/small.jpg"
    side=2000; q=85; ok=0
    for _ in 1 2 3; do
      if downscale "$IMG" "$OUT" "$side" "$q" 2>/dev/null && [ -s "$OUT" ]; then
        n="$(wc -c < "$OUT" | tr -d ' ')"
        if [ "$n" -le "$LIMIT" ]; then ok=1; break; fi
      fi
      side=$(( side * 3 / 4 )); q=$(( q - 15 )); [ "$q" -lt 40 ] && q=40
    done
    if [ "$ok" != "1" ]; then
      echo "الصورة $(human "$SIZE") ومعرفتش أصغّرها تحت 1 ميجا (محتاج ImageMagick أو ffmpeg). صغّرها بنفسك الأول." >&2
      exit 1
    fi
    SEND_FILE="$OUT"
    echo "الصورة $(human "$SIZE") — أكبر من حد الميجا، فصغّرتها لـ $(human "$(wc -c < "$OUT" | tr -d ' ')") قبل النداء." >&2
  else
    echo "حجم الصورة $(human "$SIZE") — جوه حد الميجا." >&2
  fi
fi

# ---------- ٣) النداء ----------
echo "المحرك: Engine $ENGINE | isTable=true | language=auto | detectOrientation=true" >&2
if [ "$IS_URL" = "1" ]; then
  HTTP="$(curl -sS -K "$CURL_CONF" -o "$BODY" -w '%{http_code}' --max-time 180 -G "$ENDPOINT_URL" \
            --data-urlencode "url=$IMG" \
            --data-urlencode "OCREngine=$ENGINE" \
            --data-urlencode "isTable=true" \
            --data-urlencode "language=auto" \
            --data-urlencode "detectOrientation=true" \
            --data-urlencode "scale=true" || true)"
else
  MIME="$(mime_of "$SEND_FILE")"
  HTTP="$(curl -sS -K "$CURL_CONF" -o "$BODY" -w '%{http_code}' --max-time 180 \
            --form "file=@${SEND_FILE};type=${MIME}" \
            --form "OCREngine=$ENGINE" \
            --form "isTable=true" \
            --form "language=auto" \
            --form "detectOrientation=true" \
            --form "scale=true" \
            "$ENDPOINT_FILE" || true)"
fi
[ -n "$HTTP" ] || HTTP=000
if [ "$HTTP" = "000" ]; then
  echo "فشل الاتصال بـ OCR.space (شبكة أو تايم آوت). جرّب تاني، ولو استمر شوف https://status.ocr.space" >&2
  exit 3
fi
if ! jq -e . "$BODY" >/dev/null 2>&1; then
  echo "الرد مش JSON (HTTP $HTTP). أول 500 حرف من الرد:" >&2
  head -c 500 "$BODY" >&2; echo >&2
  exit 3
fi

EXITCODE="$(jq -r '.OCRExitCode // empty' "$BODY")"
# شكلين للخطأ: ParsedResults/ErrorMessage في الرد العادي، و{"error":"E555...","details":"..."} لما المفتاح نفسه مرفوض
ERRMSG="$(jq -r 'if (.ErrorMessage|type)=="array" then (.ErrorMessage|join(" | "))
                 elif (.ErrorMessage|type)=="string" then .ErrorMessage
                 elif (.error|type)=="string" then .error
                 else "" end' "$BODY")"
ERRDET="$(jq -r 'if (.ErrorDetails|type)=="array" then (.ErrorDetails|join(" | "))
                 elif (.details|type)=="string" then .details
                 else (.ErrorDetails // "" | tostring) end' "$BODY")"
RETRY="$(jq -r '.retryAfter // empty' "$BODY")"
CODE="$(printf '%s %s' "$ERRMSG" "$ERRDET" | grep -o 'E[0-9][0-9][0-9]' | head -1 || true)"

# ---------- ٤) أكواد الخطأ برسائل عربية ----------
explain_error() {
  case "$1" in
    E550|E555) echo "المفتاح غير صالح ($1). راجع «OCR.space API key» في الخزنة، أو اطلب مفتاح جديد من https://ocr.space/ocrapi/freekey" ;;
    E554) echo "مفاتيح مجانية كتير من نفس الـIP (E554). استخدم مفتاح واحد ثابت من غير تبديل." ;;
    E553) echo "وصلت لحد السرعة (E553)${2:+ — استنى $2 ثانية}. أعد المحاولة بعد شوية، أو حوّل على Engine 2، أو استخدم 12_read_image.sh." ;;
    E581) echo "مفتاح helloworld التجريبي خلص (E581). حط مفتاحك الشخصي، مش المفتاح المشترك." ;;
    E582) echo "وصلت لحد الطلبات على المفتاح (E582)${2:+ — استنى $2 ثانية}. أعد المحاولة بعد شوية، أو حوّل على Engine 2." ;;
    E583) echo "المفتاح قديم (15 حرف) وبحدود أقل (E583). مفتاح جديد بيرجّع الحدود الكاملة." ;;
    E584) echo "مفتاح helloworld التجريبي وصل حده (E584). حط مفتاحك الشخصي." ;;
    E551) echo "الـendpoint المجاني مشغول دلوقتي (E551). استنى دقيقة وأعد المحاولة، أو حوّل على 12_read_image.sh (موديل رؤية)." ;;
    E571) echo "الخدمة المجانية مشغولة مؤقتًا (E571). استنى دقيقة وأعد المحاولة، أو حوّل على 12_read_image.sh." ;;
    *)     return 1 ;;
  esac
}

if [ -n "$CODE" ]; then
  if ! explain_error "$CODE" "$RETRY" >&2; then
    echo "OCR.space رجّع خطأ $CODE (HTTP $HTTP): $ERRMSG $ERRDET" >&2
  fi
  [ -n "$RETRY" ] && echo "retryAfter: $RETRY ثانية" >&2
  exit 5
fi
if [ "$HTTP" -ge 400 ]; then
  case "$HTTP" in
    403) echo "مرفوض (403): غالبًا المفتاح غلط أو مش مفعّل. $ERRMSG $ERRDET" >&2 ;;
    413) echo "الملف كبير (413): حد الخطة المجانية 1 ميجا. صغّر الصورة وأعد المحاولة." >&2 ;;
    429) echo "حد السرعة (429)${RETRY:+ — استنى $RETRY ثانية}. أعد المحاولة بعد شوية." >&2 ;;
    503) echo "الخدمة مشغولة (503). استنى دقيقة وأعد المحاولة، أو حوّل على 12_read_image.sh." >&2 ;;
    *)   echo "فشل الطلب (HTTP $HTTP): $ERRMSG $ERRDET" >&2 ;;
  esac
  exit 5
fi

# ---------- ٥) الناتج ----------
MS="$(jq -r '.ProcessingTimeInMilliseconds // "?"' "$BODY")"
TEXT="$(jq -r '.ParsedResults[]?.ParsedText // empty' "$BODY")"
BADPAGES="$(jq -r '[.ParsedResults[]? | select((.FileParseExitCode // 1) != 1) | (.FileParseExitCode|tostring)] | join(", ")' "$BODY")"

echo "كود القراءة: ${EXITCODE:-?} | الوقت: ${MS} مللي | HTTP $HTTP" >&2
case "${EXITCODE:-}" in
  1) ;;
  2) echo "قراءة جزئية (OCRExitCode=2): في جزء من الصورة ما اتقراش — راجع الصورة بعينك." >&2 ;;
  3) echo "الخدمة فشلت في القراءة (OCRExitCode=3). $ERRMSG $ERRDET" >&2; exit 5 ;;
  4) echo "خطأ قاتل (OCRExitCode=4). $ERRMSG $ERRDET" >&2; exit 5 ;;
esac
[ -n "$BADPAGES" ] && echo "صفحات/أجزاء رجعت بكود فشل: $BADPAGES (0 = الملف مش موجود، -10 = فشل قراءة، -20 = تايم آوت، -30 = خطأ تحقق)." >&2
if [ -z "${TEXT//[[:space:]]/}" ]; then
  echo "مفيش نص في الرد. جرّب Engine 3، أو صورة أوضح، أو حوّل على 12_read_image.sh." >&2
  exit 4
fi

printf '%s\n' "$TEXT"

cat >&2 <<'W'

⚠️ تحذير: كل رقم مقروء من صورة «غير مؤكد» لحد ما يتطابق مع المصدر أو مع صف في الماستر (R70).
ممنوع يتكتب في شيت أو فاتورة على إنه مؤكد قبل المطابقة.
W
