package com.nabd.money.agents

/** A request is not a completed transfer, even when its notification contains an amount. */
internal object InstaPayRequest {
    enum class Kind { SENT, RECEIVED, UNKNOWN }

    private val request = Regex(
        """\b(?:collect(?:ion)?(?:\s+request)?|request(?:ed)?\s+(?:money|payment|to\s+pay)|payment\s+request|money\s+request|pay\s+request)\b|طلب\s+(?:ال)?(?:تحصيل|دفع|فلوس|أموال)|مطالب[هة]\s+(?:بالدفع|مالية)""",
        RegexOption.IGNORE_CASE,
    )
    private val settled = Regex(
        """\b(?:payment\s+(?:was\s+)?received|you\s+have\s+received\s+(?:EGP\s*)?[\d٠-٩][\d٠-٩.,]*|request\s+(?:has\s+been\s+|was\s+)?paid|collect(?:ion)?\s+request\s+(?:has\s+been\s+|was\s+)?paid|paid\s+(?:your\s+)?(?:collect|payment|money)\s+request)\b|تم\s+(?:دفع|تحصيل)\s+(?:طلب|المبلغ)|تم\s+استلام\s+(?:المبلغ|الفلوس|[\d٠-٩])|وصلت\s+الفلوس""",
        RegexOption.IGNORE_CASE,
    )
    private val sent = Regex(
        """\b(?:your\s+(?:collect|payment|money)\s+request|you\s+(?:have\s+)?(?:sent|requested)|request\s+(?:has\s+been\s+)?sent|requested\s+from)\b|(?:أرسلت|ارسلت|بعت|طلبت|تم\s+[إا]رسال)\s+(?:طلب\s+)?(?:تحصيل|دفع|فلوس|أموال)?""",
        RegexOption.IGNORE_CASE,
    )
    private val received = Regex(
        """\b(?:you\s+(?:have\s+)?received\s+(?:a\s+)?(?:collect|payment|money)\s+request|(?:has|have)\s+requested\s+(?:money|payment)\s+from\s+you|request\s+from)\b|(?:وصلك|استلمت|تلقيت|لديك)\s+طلب|طلب\s+(?:دفع|تحصيل)\s+من""",
        RegexOption.IGNORE_CASE,
    )
    private val paidToYou = Regex(
        """\byour\s+(?:collect|payment|money)\s+request\b.{0,80}\b(?:has been|was|is now)\s+paid\b|(?:طلب\s+التحصيل\s+(?:الخاص\s+بك|الذي\s+أرسلته)).{0,80}(?:تم\s+دفعه|اتدفع|تم\s+تحصيله)""",
        setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL),
    )

    fun paidToYou(text: String): Boolean = paidToYou.containsMatchIn(text)

    fun pending(text: String): Kind? {
        if (!request.containsMatchIn(text) || settled.containsMatchIn(text) || paidToYou(text)) return null
        return when {
            sent.containsMatchIn(text) -> Kind.SENT
            received.containsMatchIn(text) -> Kind.RECEIVED
            else -> Kind.UNKNOWN
        }
    }
}
