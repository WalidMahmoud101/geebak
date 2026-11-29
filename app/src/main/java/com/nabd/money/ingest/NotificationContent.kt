package com.nabd.money.ingest

import android.app.Notification

/** Notification styles put the transaction in different extras on different devices. */
internal object NotificationContent {
    data class Candidate(val title: String, val text: String)

    fun candidates(notification: Notification, includeTitleOnly: Boolean = false): List<Candidate> {
        val extras = notification.extras
        val title = sequenceOf(Notification.EXTRA_TITLE, Notification.EXTRA_TITLE_BIG)
            .mapNotNull { extras.getCharSequence(it)?.toString()?.trim() }
            .firstOrNull { it.isNotBlank() }.orEmpty()

        val bodies = linkedSetOf<String>()
        fun addBody(value: CharSequence?) {
            value?.toString()?.trim()?.takeIf { it.isNotBlank() && it != title }?.let(bodies::add)
        }
        addBody(extras.getCharSequence(Notification.EXTRA_BIG_TEXT))
        addBody(extras.getCharSequence(Notification.EXTRA_TEXT))
        val lines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
            ?.map { it.toString().trim() }?.filter { it.isNotBlank() }.orEmpty()
        if (lines.isNotEmpty()) addBody(lines.joinToString("\n"))
        addBody(extras.getCharSequence(Notification.EXTRA_SUB_TEXT))
        addBody(extras.getCharSequence(Notification.EXTRA_SUMMARY_TEXT))

        return buildList {
            bodies.forEach { add(Candidate(title, it)) }
            // Some InstaPay alerts put the entire transfer in the title.
            if (includeTitleOnly && title.isNotBlank()) add(Candidate("", title))
        }.distinct()
    }
}
