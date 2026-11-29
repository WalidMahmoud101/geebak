package com.nabd.money.ingest

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.provider.Telephony
import androidx.core.content.ContextCompat
import com.nabd.money.agents.AgentEngine
import com.nabd.money.agents.RawMessage
import com.nabd.money.data.TxnSource

/** بيفحص الرسائل القديمة في الصندوق علشان يبني تاريخ مصاريفك من أول يوم */
object InboxScanner {
    data class Result(val scanned: Int, val captured: Int)

    /**
     * مراجعة شاملة: يصلّح العمليات اللي اتسجلت غلط، يلقط اللي فاته (شحن الرصيد مثلاً)، ويرجّع الأرصدة من آخر رصيد حقيقي في الرسايل.
     * بيقرا رسايل الـ120 يوم اللي فاتت بس.
     */
    suspend fun heal(ctx: Context, engine: AgentEngine, days: Int = 120, reviewNotifications: Boolean = false): String {
        val canReadSms = ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED
        if (!canReadSms && !reviewNotifications) return "محتاج إذن الرسايل"
        val fixes = engine.revalidate()
        val messages = if (canReadSms) readMessages(ctx, days) else emptyList()
        val captured = messages.count { engine.ingest(it, notify = false) != null }
        val rebalanced = engine.rebuildBalances(messages)
        val summary = "اتحذف ${fixes.removed} عملية غلط، واتصلح ${fixes.fixed}، واتضاف ${captured} جديدة، واتظبط رصيد $rebalanced حساب"
        if (!reviewNotifications) return summary

        val notifications = NotificationCatcher.reviewActive()
        val notificationSummary = if (notifications == null) "إشعارات التطبيقات مش متاحة للمراجعة" else "اتراجعت إشعارات التطبيقات المتاحة"
        val smsSummary = if (canReadSms) summary else "$summary. محتاج إذن الرسايل"
        return "$smsSummary. $notificationSummary"
    }

    suspend fun scan(ctx: Context, engine: AgentEngine, days: Int, notify: Boolean = false): Result {
        if (ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_SMS) != PackageManager.PERMISSION_GRANTED) {
            return Result(0, 0)
        }
        val messages = readMessages(ctx, days)
        return Result(messages.size, messages.count { engine.ingest(it, notify) != null })
    }

    private fun readMessages(ctx: Context, days: Int): List<RawMessage> {
        val since = System.currentTimeMillis() - days * 86_400_000L
        val messages = mutableListOf<RawMessage>()
        ctx.contentResolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            arrayOf(Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE),
            "${Telephony.Sms.DATE} > ?", arrayOf(since.toString()), "${Telephony.Sms.DATE} ASC"
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val address = cursor.getString(0) ?: continue
                val body = cursor.getString(1) ?: continue
                messages += RawMessage(TxnSource.SMS, address, text = body, timestamp = cursor.getLong(2))
            }
        }
        return messages
    }
}
