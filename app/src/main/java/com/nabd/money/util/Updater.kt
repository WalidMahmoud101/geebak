package com.nabd.money.util

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import androidx.core.content.FileProvider
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference
import kotlin.concurrent.thread
import kotlin.coroutines.resume

sealed interface UpdateState {
    data object Idle : UpdateState
    data object Checking : UpdateState
    data object UpToDate : UpdateState
    data class Available(val release: Updater.Release) : UpdateState
    data class Downloading(val release: Updater.Release, val progress: Float) : UpdateState
    data class Ready(val release: Updater.Release, val file: File) : UpdateState
    data class Error(val message: String) : UpdateState
}

/** الجملة اللي بتوصف الحالة، في كل مكان بيعرض التحديث */
fun UpdateState.status(): String = when (this) {
    is UpdateState.Checking -> "بيدور على تحديث…"
    is UpdateState.UpToDate -> "عندك آخر نسخة ✓"
    is UpdateState.Available -> "في نسخة جديدة: ${release.name}"
    is UpdateState.Downloading -> "بينزل ${(progress * 100).toInt()}%"
    is UpdateState.Ready -> "جاهز للتثبيت"
    is UpdateState.Error -> message
    is UpdateState.Idle -> "التحديثات بتوصل لوحدها"
}

/** الزرار لازم يعمل حاجة في كل حالة. null وهو بيدور، لأن مفيش حاجة تتعمل */
fun UpdateState.action(): String? = when (this) {
    is UpdateState.Checking -> "وقّف"
    is UpdateState.Available -> "نزّل وثبّت"
    is UpdateState.Downloading -> "وقّف"
    is UpdateState.Ready -> "ثبّت"
    else -> "اتحقق"
}

/** "اتحقق" بيفضل جنب أي زرار تاني، إلا لو هو نفسه الزرار الأساسي أو الفحص شغال */
fun UpdateState.showsRecheck(): Boolean = this !is UpdateState.Checking && action() != "اتحقق"

/**
 * التحديث التلقائي من GitHub Releases: كل نسخة جديدة بتتنشر كـ release اسمه v<versionCode>
 * وجواه ملف nabd.apk. التطبيق بيشيك، ينزل، ويفتح شاشة التثبيت.
 * ده الاتصال الوحيد بالنت في التطبيق، وبياناتك المالية مابتطلعش من الموبايل.
 */
object Updater {
    /** اسم الريبو هيتغير لـ geebak. بنجرب الاتنين علشان التحديث مايقفش قبل التغيير ولا بعده */
    private const val REPO = "WalidMahmoud101/geebak"

    data class Release(
        val versionCode: Int,
        val name: String,
        val notes: String,
        val apkUrl: String,
        val sizeBytes: Long,
    )

    /** لقينا نسخة أحدث من اللي بينزل دلوقتي؟ */
    fun isNewer(found: Release?, current: Release): Boolean = found != null && found.versionCode > current.versionCode

    /** نتيجة الفحص: نسخة، أو سبب إننا ماقدرناش نوصل (علشان نقولك ليه بالظبط) */
    data class Check(val release: Release?, val error: String?)

    suspend fun latest(): Release? = check().release

    /**
     * بيجرب API بتاع GitHub الأول (فيه الحجم وملاحظات النسخة)، ولو فشل (حد الطلبات، حجب، بطء…)
     * بيجرب صفحة النسخة الأخيرة العادية اللي مالهاش حد طلبات، وبعدها بنزل الملف من رابطه المباشر.
     */
    suspend fun check(): Check = withContext(Dispatchers.IO) {
        val api = runCatching { fromApi(REPO) }
        val release = api.getOrNull()
        if (release != null && release.versionCode > com.nabd.money.BuildConfig.VERSION_CODE) {
            return@withContext Check(release, null)
        }
        val page = runCatching { fromReleasePage(REPO) }
        val verified = page.getOrNull()
        if (verified == null) {
            Check(null, (page.exceptionOrNull() ?: api.exceptionOrNull())?.let(::explain))
        } else {
            Check(listOfNotNull(release, verified).maxBy { it.versionCode }, null)
        }
    }

    private class HttpFail(val code: Int) : Exception("HTTP $code")

    private fun open(url: String, redirects: Boolean = true): HttpURLConnection {
        val c = URL(url).openConnection() as HttpURLConnection
        c.instanceFollowRedirects = redirects
        c.useCaches = false
        c.setRequestProperty("Cache-Control", "no-cache")
        c.connectTimeout = 6_000
        c.readTimeout = 8_000
        c.setRequestProperty("User-Agent", "Nabd/${com.nabd.money.BuildConfig.VERSION_NAME} (Android)")
        return c
    }

    private fun fromApi(repo: String): Release? {
        val c = open("https://api.github.com/repos/$repo/releases/latest?check=${System.currentTimeMillis()}")
        c.setRequestProperty("Accept", "application/vnd.github+json")
        if (c.responseCode != 200) throw HttpFail(c.responseCode)
        val o = JSONObject(c.inputStream.bufferedReader().use { it.readText() })
        val code = o.getString("tag_name").filter { it.isDigit() }.toIntOrNull() ?: return null
        val assets = o.getJSONArray("assets")
        val apk = (0 until assets.length()).map { assets.getJSONObject(it) }
            .firstOrNull { it.getString("name").endsWith(".apk") } ?: return null
        return Release(
            versionCode = code,
            name = o.optString("name").ifBlank { o.getString("tag_name") },
            notes = o.optString("body"),
            apkUrl = apk.getString("browser_download_url"),
            sizeBytes = apk.optLong("size"),
        )
    }

    /** من غير API: github.com/.../releases/latest بيحوّل لصفحة آخر نسخة (v17)، ومنها نعرف رقم النسخة ورابط الملف */
    private fun fromReleasePage(repo: String): Release? {
        var url = "https://github.com/$repo/releases/latest?check=${System.currentTimeMillis()}"
        // بعد تغيير اسم الريبو، GitHub بيحوّل للاسم الجديد الأول، وبعدها لصفحة النسخة
        repeat(3) {
            val c = open(url, redirects = false)
            c.requestMethod = "HEAD"
            if (c.responseCode !in 300..399) throw HttpFail(c.responseCode)
            val location = c.getHeaderField("Location") ?: return null
            releaseFromLocation(URL(URL(url), location).toString())?.let { return it }
            url = URL(URL(url), location).toString()
        }
        return null
    }

    fun releaseFromLocation(location: String?): Release? {
        val tag = location?.substringAfter("/releases/tag/", "")?.substringBefore('?')?.trim('/').orEmpty()
        val code = tag.filter { it.isDigit() }.toIntOrNull() ?: return null
        val repo = location?.substringAfter("github.com/", "")?.substringBefore("/releases/")?.takeIf { it.isNotEmpty() } ?: REPO
        return Release(
            versionCode = code,
            name = "جيبك (النسخة $code)",
            notes = "",
            apkUrl = "https://github.com/$repo/releases/download/$tag/nabd.apk",
            sizeBytes = 0,
        )
    }

    /** السبب بالعربي، علشان تعرف المشكلة من النت ولا من السيرفر ولا من الموبايل */
    fun explain(e: Throwable): String = when (e) {
        is java.net.UnknownHostException -> "مفيش اتصال بالنت، أو موقع GitHub محجوب على شبكتك"
        is java.net.SocketTimeoutException -> "النت بطيء أو بيقطع"
        is javax.net.ssl.SSLException -> "مشكلة أمان في الاتصال، اتأكد إن تاريخ وساعة الموبايل صح"
        is HttpFail -> when (e.code) {
            403, 429 -> "السيرفر رفض مؤقتاً (كتير طلبات)، جرب بعد شوية"
            404 -> "ماوجدتش النسخة على السيرفر"
            else -> "السيرفر رد بخطأ ${e.code}"
        }
        else -> e.javaClass.simpleName
    }

    private fun dir(ctx: Context) = File(ctx.cacheDir, "updates").apply { mkdirs() }

    /**
     * لو النسخة دي اتنزلت قبل كده: نتأكد إن الملف كامل وسليم (الحجم، وإنه جيبك بنفس رقم النسخة)
     * ونرجعه علشان مانزلوش تاني. أي ملف ناقص أو قديم أو بايظ بيتمسح.
     */
    suspend fun cached(ctx: Context, r: Release): File? = withContext(Dispatchers.IO) {
        val keep = File(dir(ctx), "nabd-${r.versionCode}.apk")
        dir(ctx).listFiles()?.filter { it != keep }?.forEach { it.delete() }
        if (!keep.exists()) return@withContext null
        val sizeOk = r.sizeBytes <= 0 || keep.length() == r.sizeBytes
        val info = if (sizeOk) runCatching { ctx.packageManager.getPackageArchiveInfo(keep.path, 0) }.getOrNull() else null
        val valid = info != null && info.packageName == ctx.packageName &&
            androidx.core.content.pm.PackageInfoCompat.getLongVersionCode(info) == r.versionCode.toLong()
        if (valid) keep else { keep.delete(); null }
    }

    /** بعد ما التطبيق يتحدث: نمسح ملفات التحديث اللي خلصت */
    fun cleanup(ctx: Context, currentVersionCode: Int) {
        dir(ctx).listFiles()?.forEach { f ->
            val code = f.name.removePrefix("nabd-").substringBefore('.').toIntOrNull()
            if (code == null || code <= currentVersionCode) f.delete()
        }
    }

    suspend fun download(ctx: Context, r: Release, onProgress: (Float) -> Unit): File? {
        // مرتين: النت ساعات بيقطع في نص التحميل
        return downloadOnce(ctx, r, onProgress) ?: downloadOnce(ctx, r, onProgress)
    }

    /**
     * التحميل في thread لوحده، لأن القراية من النت مابتحسش بالإلغاء. زرار "وقّف" بيرجع على طول،
     * والـ thread بيقفل لوحده. كل محاولة ليها ملف مؤقت باسمها علشان القديمة ماتلمسش الجديدة.
     */
    private suspend fun downloadOnce(ctx: Context, r: Release, onProgress: (Float) -> Unit): File? = suspendCancellableCoroutine { cont ->
        val dir = dir(ctx)
        val stopped = AtomicBoolean(false)
        val connection = AtomicReference<HttpURLConnection?>()
        val out = File(dir, "nabd-${r.versionCode}-${System.nanoTime()}.part")
        cont.invokeOnCancellation {
            stopped.set(true)
            out.delete()
            thread(isDaemon = true) { runCatching { connection.get()?.disconnect() } }
        }
        thread(isDaemon = true, name = "nabd-update") {
            val file = try {
                fetch(dir, r, out, stopped, connection, onProgress)
            } catch (_: Exception) {
                null
            } finally {
                out.delete()
            }
            cont.resume(file)
        }
    }

    private fun fetch(dir: File, r: Release, out: File, stopped: AtomicBoolean, connection: AtomicReference<HttpURLConnection?>, onProgress: (Float) -> Unit): File? {
        dir.listFiles()?.filter { it != out }?.forEach { it.delete() }
        // بينزل في ملف مؤقت ويتسمى باسمه الحقيقي لما يخلص بس، علشان الناقص مايتحسبش نازل
        val final = File(dir, "nabd-${r.versionCode}.apk")
        var url = URL(r.apkUrl)
        var c: HttpURLConnection
        // GitHub بيحول التحميل لسيرفر تاني
        while (true) {
            c = url.openConnection() as HttpURLConnection
            connection.set(c)
            c.instanceFollowRedirects = false
            c.connectTimeout = 20_000
            c.readTimeout = 60_000
            c.setRequestProperty("User-Agent", "Nabd/${com.nabd.money.BuildConfig.VERSION_NAME} (Android)")
            if (c.responseCode in 300..399) {
                url = URL(url, c.getHeaderField("Location")); c.disconnect(); continue
            }
            break
        }
        if (c.responseCode != 200) return null
        val total = c.contentLengthLong.takeIf { it > 0 } ?: r.sizeBytes
        c.inputStream.use { input ->
            out.outputStream().use { output ->
                val buf = ByteArray(64 * 1024)
                var done = 0L
                while (!stopped.get()) {
                    val n = input.read(buf)
                    if (n < 0) break
                    output.write(buf, 0, n)
                    done += n
                    if (total > 0) onProgress(done.toFloat() / total)
                }
            }
        }
        val expected = if (r.sizeBytes > 0) r.sizeBytes else total
        if (stopped.get() || (expected > 0 && out.length() != expected)) return null
        return final.takeIf { out.renameTo(it) }
    }

    fun install(ctx: Context, file: File) {
        val pm = ctx.packageManager
        if (!pm.canRequestPackageInstalls()) {
            // أول مرة بس: لازم تسمح لجيبك يثبت تحديثاته
            ctx.startActivity(
                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${ctx.packageName}"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
            return
        }
        val uri = FileProvider.getUriForFile(ctx, "${ctx.packageName}.files", file)
        ctx.startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        )
    }
}
