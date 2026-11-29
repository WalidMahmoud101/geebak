package com.nabd.money.util

import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.YearMonth
import java.time.ZoneId
import java.util.Locale

object Dates {
    private val zone: ZoneId get() = ZoneId.systemDefault()

    val MONTHS = listOf(
        "يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو",
        "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر"
    )
    private val DAYS = listOf("الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت", "الأحد")
    private val english get() = com.nabd.money.ui.i18n.Language.current == "en"
    private val monthsEn = listOf("January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December")
    private val daysEn = listOf("Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday")
    fun monthName(month: Int) = if (english) monthsEn[month - 1] else MONTHS[month - 1]

    fun toLocal(ts: Long): LocalDateTime = LocalDateTime.ofInstant(Instant.ofEpochMilli(ts), zone)

    fun time(ts: Long): String {
        val d = toLocal(ts)
        val h = if (d.hour % 12 == 0) 12 else d.hour % 12
        return "%d:%02d %s".format(Locale.US, h, d.minute, if (english) (if (d.hour < 12) "AM" else "PM") else (if (d.hour < 12) "ص" else "م"))
    }

    fun dayHeader(ts: Long): String {
        val d = toLocal(ts).toLocalDate()
        val today = LocalDate.now(zone)
        return when (d) {
            today -> if (english) "Today" else "النهاردة"
            today.minusDays(1) -> if (english) "Yesterday" else "امبارح"
            else -> if (english) "${daysEn[d.dayOfWeek.value - 1]}, ${monthName(d.monthValue)} ${d.dayOfMonth}" else "${DAYS[d.dayOfWeek.value - 1]} ${d.dayOfMonth} ${monthName(d.monthValue)}"
        }
    }

    fun date(ts: Long): String {
        val d = toLocal(ts)
        return if (english) "${monthName(d.monthValue)} ${d.dayOfMonth}, ${d.year}" else "${d.dayOfMonth} ${monthName(d.monthValue)} ${d.year}"
    }

    fun full(ts: Long) = "${date(ts)} • ${time(ts)}"

    fun monthLabel(ym: YearMonth) = "${monthName(ym.monthValue)} ${ym.year}"

    fun relative(ts: Long?): String {
        if (ts == null || ts == 0L) return if (english) "Not yet" else "لسه"
        val diff = System.currentTimeMillis() - ts
        val min = diff / 60_000
        return when {
            min < 1 -> if (english) "Just now" else "دلوقتي"
            min < 60 -> if (english) "$min min ago" else "من $min د"
            min < 60 * 24 -> if (english) "${min / 60} hr ago" else "من ${min / 60} س"
            else -> if (english) "${min / (60 * 24)} days ago" else "من ${min / (60 * 24)} يوم"
        }
    }

    fun toEpoch(d: LocalDate): Long = d.atStartOfDay(zone).toInstant().toEpochMilli()

    fun dayKey(ts: Long): Long = toLocal(ts).toLocalDate().toEpochDay()

    fun monthRange(ym: YearMonth): Pair<Long, Long> {
        val from = ym.atDay(1).atStartOfDay(zone).toInstant().toEpochMilli()
        val to = ym.plusMonths(1).atDay(1).atStartOfDay(zone).toInstant().toEpochMilli() - 1
        return from to to
    }

    fun dayRange(ts: Long): Pair<Long, Long> {
        val d = toLocal(ts).toLocalDate()
        val from = d.atStartOfDay(zone).toInstant().toEpochMilli()
        val to = d.plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli() - 1
        return from to to
    }
}
