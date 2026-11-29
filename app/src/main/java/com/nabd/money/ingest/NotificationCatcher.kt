package com.nabd.money.ingest

import android.app.Notification
import android.provider.Telephony
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import com.nabd.money.NabdApp
import com.nabd.money.agents.RawMessage
import com.nabd.money.data.TxnSource
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * بيقرا إشعارات التطبيقات اللي مالهاش رسائل SMS:
 * InstaPay، RedotPay، Kast، Binance، Google Wallet، تطبيقات البنوك والمحافظ.
 */
class NotificationCatcher : NotificationListenerService() {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    // تطبيقات الرسائل والشات: الـ SMS بتتقري من SmsReceiver، والشات مش فلوس
    private val skip = setOf(
        "com.google.android.apps.messaging", "com.samsung.android.messaging", "com.android.mms",
        "com.android.messaging", "com.whatsapp", "com.whatsapp.w4b", "com.facebook.orca",
        "org.telegram.messenger", "com.android.systemui", "android", "com.google.android.gm",
    )

    /** أول ما الخدمة تشتغل: نلقط الإشعارات اللي لسه ظاهرة (وصلت والخدمة واقفة) */
    override fun onListenerConnected() {
        runCatching { activeNotifications }.getOrNull()?.forEach { handle(it) }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        handle(sbn)
    }

    private fun handle(sbn: StatusBarNotification?) {
        sbn ?: return
        val pkg = sbn.packageName
        if (pkg == packageName || pkg in skip) return
        if (pkg == runCatching { Telephony.Sms.getDefaultSmsPackage(this) }.getOrNull()) return
        val n = sbn.notification ?: return
        // InstaPay may put the useful text on a grouped summary rather than a child.
        if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0 && pkg != INSTAPAY_PACKAGE) return
        if (n.flags and Notification.FLAG_ONGOING_EVENT != 0) return
        val candidates = NotificationContent.candidates(n, includeTitleOnly = pkg == INSTAPAY_PACKAGE)
        if (candidates.isEmpty()) return

        val label = runCatching {
            packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
        }.getOrDefault("")

        val app = application as NabdApp
        scope.launch {
            for (candidate in candidates) {
                val message = RawMessage(
                    channel = TxnSource.NOTIFICATION,
                    sender = pkg,
                    appLabel = label,
                    title = candidate.title,
                    text = candidate.text,
                    timestamp = sbn.postTime,
                )
                if (pkg == INSTAPAY_PACKAGE && app.engine.captureInstaPayRequest(message)) break
                val saved = app.engine.ingest(message)
                if (saved != null) break
            }
        }
    }

    override fun onDestroy() {
        scope.cancel()
        super.onDestroy()
    }

    companion object {
        const val INSTAPAY_PACKAGE = "com.egyptianbanks.instapay"
    }
}
