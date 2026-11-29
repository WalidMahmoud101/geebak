package com.nabd.money.util

import android.Manifest
import android.annotation.SuppressLint
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.nabd.money.R
import com.nabd.money.agents.AgentRegistry
import com.nabd.money.data.Account
import com.nabd.money.data.Direction
import com.nabd.money.data.Insight
import com.nabd.money.data.Txn
import com.nabd.money.ui.MainActivity

object Notifier {
    private const val CH_CAPTURE = "captures"
    private const val CH_ALERTS = "alerts"

    val tones = mapOf("default" to "صوت النظام الحالي", "geebak_bell" to "جرس جيبك", "geebak_drop" to "قطرة", "geebak_spark" to "لمعة", "geebak_snore" to "شخرة (تجريبية)", "silent" to "صامت")
    fun tone(ctx: Context) = ctx.getSharedPreferences("nabd", Context.MODE_PRIVATE).getString("notification_tone", "default")?.takeIf { it in tones } ?: "default"
    private fun prefs(ctx: Context) = ctx.getSharedPreferences("nabd", Context.MODE_PRIVATE)
    fun volume(ctx: Context) = prefs(ctx).getInt("tone_volume", 100)
    fun vibrate(ctx: Context) = prefs(ctx).getBoolean("tone_vibrate", false)
    fun saveTone(ctx: Context, value: String, volume: Int, vibrate: Boolean) {
        if (value in tones && volume in listOf(25, 60, 100)) prefs(ctx).edit()
            .putString("notification_tone", value).putInt("tone_volume", volume)
            .putBoolean("tone_vibrate", vibrate).apply()
    }

    fun toneUri(ctx: Context, value: String, volume: Int): android.net.Uri? = when (value) {
        "default" -> android.provider.Settings.System.DEFAULT_NOTIFICATION_URI
        "silent" -> null
        else -> android.net.Uri.parse("android.resource://${ctx.packageName}/raw/$value${if (volume == 100) "" else "_$volume"}")
    }

    private fun selectedChannel(ctx: Context, base: String): String {
        val value = tone(ctx)
        val vibration = vibrate(ctx)
        val level = if (value.startsWith("geebak_")) volume(ctx) else 100
        if (value == "default" && !vibration && !prefs(ctx).contains("tone_vibrate")) return base
        val manager = ctx.getSystemService(NotificationManager::class.java)
        val id = "${base}_${value}_${level}_$vibration"
        if (manager.getNotificationChannel(id) == null) {
            val name = if (base == CH_CAPTURE) "العمليات الملتقطة" else "تنبيهات الوكلاء"
            val importance = if (base == CH_CAPTURE) NotificationManager.IMPORTANCE_DEFAULT else NotificationManager.IMPORTANCE_HIGH
            val channel = NotificationChannel(id, "$name • ${tones[value]}", importance)
            val audio = android.media.AudioAttributes.Builder().setUsage(android.media.AudioAttributes.USAGE_NOTIFICATION).build()
            channel.enableVibration(vibration)
            channel.setSound(toneUri(ctx, value, level), audio)
            manager.createNotificationChannel(channel)
        }
        return id
    }

    fun ensureChannels(ctx: Context) {
        val nm = ctx.getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(
            NotificationChannel(CH_CAPTURE, "العمليات الملتقطة", NotificationManager.IMPORTANCE_LOW)
        )
        nm.createNotificationChannel(
            NotificationChannel(CH_ALERTS, "تنبيهات الوكلاء", NotificationManager.IMPORTANCE_HIGH)
        )
    }

    fun capture(ctx: Context, t: Txn, account: Account) {
        val english = com.nabd.money.ui.i18n.Language.current == "en"
        val agent = AgentRegistry.byId(t.agentId)?.name ?: "جيبك"
        val verb = if (english) (if (t.direction == Direction.OUT) "Charged" else "Received") else (if (t.direction == Direction.OUT) "اتخصم" else "اتضاف")
        val title = "$verb ${Money.fmt(t.amount, t.currency)} • ${account.name}"
        val rest = Money.fmt(account.balance, account.currency)
        val body = buildString {
            t.merchant?.let { append("$it • ") }
            append("${com.nabd.money.ui.i18n.Language.translate(t.purpose.ar)} / ${com.nabd.money.ui.i18n.Language.translate(t.category)}")
            append(if (english) "\nRemaining: $rest" else "\nالباقي: $rest")
            if (!account.balanceKnown) append(if (english) " (estimated)" else " (تقديري)")
            append(if (english) "\nCaptured by: ${com.nabd.money.ui.i18n.Language.translate(agent)}" else "\nالتقطها: $agent")
        }
        post(ctx, CH_CAPTURE, (t.id % Int.MAX_VALUE).toInt(), title, body)
    }

    fun insight(ctx: Context, i: Insight) {
        post(ctx, CH_ALERTS, 100_000 + (i.dedupKey.hashCode() and 0xFFFF), com.nabd.money.ui.i18n.Language.translate(i.title), com.nabd.money.ui.i18n.Language.translate(i.body))
    }

    fun update(ctx: Context, name: String, notes: String) {
        val english = com.nabd.money.ui.i18n.Language.current == "en"
        post(ctx, CH_ALERTS, 98, if (english) "Update available: $name" else "تحديث جديد: $name", notes.ifBlank { if (english) "Open Geebak and tap Download and install." else "افتح جيبك ودوس \"نزّل وثبّت\"." })
    }

    fun news(ctx: Context, title: String, body: String) {
        post(ctx, CH_ALERTS, 97, title, body.ifBlank { title })
    }

    fun digest(ctx: Context, title: String, body: String) {
        post(ctx, CH_ALERTS, 99, title, body)
    }

    private fun canNotify(ctx: Context) =
        Build.VERSION.SDK_INT < 33 ||
            ContextCompat.checkSelfPermission(ctx, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED

    @SuppressLint("MissingPermission")
    private fun post(ctx: Context, channel: String, id: Int, title: String, body: String) {
        if (!canNotify(ctx)) return
        val pi = PendingIntent.getActivity(
            ctx, 0,
            Intent(ctx, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        val n = NotificationCompat.Builder(ctx, selectedChannel(ctx, channel))
            .setSmallIcon(R.drawable.ic_stat_geebak)
            .setColor(0xFF2EF2B5.toInt())
            .setContentTitle(title)
            .setContentText(body.lineSequence().first())
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setContentIntent(pi)
            .setAutoCancel(true)
            .build()
        try {
            NotificationManagerCompat.from(ctx).notify(id, n)
        } catch (_: SecurityException) {
        }
    }
}
