package com.nabd.money.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import com.nabd.money.R

/** ألوان التطبيق في الوضعين. الألوان المميزة أغمق شوية في الفاتح علشان تبقى مقروءة ومريحة */
data class Palette(
    val isDark: Boolean,
    val bg: Color,
    val surface: Color,
    val surfaceHigh: Color,
    val surfaceTop: Color,
    val stroke: Color,
    val mint: Color,
    val cyan: Color,
    val gold: Color,
    val pink: Color,
    val violet: Color,
    val danger: Color,
    val text: Color,
    val textDim: Color,
    val textFaint: Color,
    val hero: List<Color>,
    val onBrand: Color,
)

// لون أساسي واحد (أخضر هادي) + محايد. باقي الألوان للمعنى بس (دخل، تحذير، أغراض)
val DarkPalette = Palette(
    isDark = true,
    bg = Color(0xFF0B0E14),
    surface = Color(0xFF12161F),
    surfaceHigh = Color(0xFF161B26),
    surfaceTop = Color(0xFF1E2431),
    stroke = Color(0xFF232A38),
    mint = Color(0xFF3DD6A3),
    cyan = Color(0xFF6AA6FF),
    gold = Color(0xFFE6B84F),
    pink = Color(0xFFF08AA4),
    violet = Color(0xFFA898FF),
    danger = Color(0xFFF07171),
    text = Color(0xFFEEF1F6),
    textDim = Color(0xFF98A2B3),
    textFaint = Color(0xFF5F6B7E),
    hero = listOf(Color(0xFF123A32), Color(0xFF0F2E2A)),
    onBrand = Color(0xFF04261C),
)

val LightPalette = Palette(
    isDark = false,
    bg = Color(0xFFF4F5F9),
    surface = Color(0xFFFFFFFF),
    surfaceHigh = Color(0xFFFFFFFF),
    surfaceTop = Color(0xFFF0F2F6),
    stroke = Color(0xFFE6E9F0),
    mint = Color(0xFF0E9A76),
    cyan = Color(0xFF2F6FDB),
    gold = Color(0xFFB9841A),
    pink = Color(0xFFD14D72),
    violet = Color(0xFF6B5BD6),
    danger = Color(0xFFD64545),
    text = Color(0xFF121826),
    textDim = Color(0xFF667085),
    textFaint = Color(0xFFA0A8B8),
    hero = listOf(Color(0xFF0F5C4A), Color(0xFF0C4B3D)),
    onBrand = Color.White,
)

/**
 * كل الشاشات بتقرا الألوان من هنا. القيمة state، فلما الوضع يتغير كل حاجة بتترسم من جديد،
 * حتى الرسوم اللي جوه Canvas.
 */
object NabdColors {
    var palette by mutableStateOf(DarkPalette)

    val Bg get() = palette.bg
    val Surface get() = palette.surface
    val SurfaceHigh get() = palette.surfaceHigh
    val SurfaceTop get() = palette.surfaceTop
    val Stroke get() = palette.stroke
    val Mint get() = palette.mint
    val Cyan get() = palette.cyan
    val Gold get() = palette.gold
    val Pink get() = palette.pink
    val Violet get() = palette.violet
    val Danger get() = palette.danger
    val Text get() = palette.text
    val TextDim get() = palette.textDim
    val TextFaint get() = palette.textFaint
    val OnBrand get() = palette.onBrand
    /** النص فوق زرار بلون واحد (Mint/Cyan) */
    val OnAccent get() = if (palette.isDark) Color(0xFF04261C) else Color.White
    val isDark get() = palette.isDark
}

/** زرار أساسي: لون واحد سادة (اتسمى Gradient من النسخ القديمة) */
val BrandGradient: Brush get() = androidx.compose.ui.graphics.SolidColor(NabdColors.Mint)
val HeroGradient: Brush get() = Brush.linearGradient(NabdColors.palette.hero)

val NabdFont = FontFamily(
    Font(R.font.ibm_plex_arabic_regular, FontWeight.Normal),
    Font(R.font.ibm_plex_arabic_medium, FontWeight.Medium),
    Font(R.font.ibm_plex_arabic_semibold, FontWeight.SemiBold),
    Font(R.font.ibm_plex_arabic_bold, FontWeight.Bold),
)

private fun style(size: Int, weight: FontWeight, line: Int = (size * 1.4).toInt()) =
    TextStyle(fontFamily = NabdFont, fontSize = size.sp, fontWeight = weight, lineHeight = line.sp)

private val typography = Typography(
    displaySmall = style(28, FontWeight.Bold, 36),
    headlineSmall = style(20, FontWeight.Bold),
    titleLarge = style(17, FontWeight.Bold),
    titleMedium = style(15, FontWeight.SemiBold),
    titleSmall = style(13, FontWeight.SemiBold),
    bodyLarge = style(15, FontWeight.Normal),
    bodyMedium = style(13, FontWeight.Normal),
    bodySmall = style(11, FontWeight.Normal),
    labelLarge = style(13, FontWeight.Medium),
    labelMedium = style(11, FontWeight.Medium),
    labelSmall = style(10, FontWeight.Medium),
)

enum class ThemeMode(val ar: String, val dark: Boolean? = null, val accent: Color? = null) {
    SYSTEM("تلقائي"),
    LIGHT("فاتح", false),
    DARK("داكن", true),
    OCEAN_LIGHT("المحيط فاتح", false, Color(0xFF215C99)),
    OCEAN_DARK("المحيط داكن", true, Color(0xFF89BFFF)),
    TEAL_LIGHT("فيروز فاتح", false, Color(0xFF126D6E)),
    TEAL_DARK("فيروز داكن", true, Color(0xFF72D7D1)),
    JADE_LIGHT("اليشم فاتح", false, Color(0xFF246745)),
    JADE_DARK("اليشم داكن", true, Color(0xFF8CDBAE)),
    OLIVE_LIGHT("زيتوني فاتح", false, Color(0xFF546524)),
    OLIVE_DARK("زيتوني داكن", true, Color(0xFFBECF83)),
    AMBER_LIGHT("كهرمان فاتح", false, Color(0xFF8A5213)),
    AMBER_DARK("كهرمان داكن", true, Color(0xFFF5C47C)),
    COPPER_LIGHT("نحاسي فاتح", false, Color(0xFF934523)),
    COPPER_DARK("نحاسي داكن", true, Color(0xFFFFAC87)),
    ROSE_LIGHT("وردي هادي فاتح", false, Color(0xFF964467)),
    ROSE_DARK("وردي هادي داكن", true, Color(0xFFF0A3C5)),
    PLUM_LIGHT("برقوقي فاتح", false, Color(0xFF79407F)),
    PLUM_DARK("برقوقي داكن", true, Color(0xFFE4A8E9)),
    IRIS_LIGHT("آيرس فاتح", false, Color(0xFF55469D)),
    IRIS_DARK("آيرس داكن", true, Color(0xFFBFB2FF)),
    SLATE_LIGHT("رمادي مزرق فاتح", false, Color(0xFF465A70)),
    SLATE_DARK("رمادي مزرق داكن", true, Color(0xFFA9BED5)),
    BERRY_LIGHT("توتي فاتح", false, Color(0xFF983D4F)),
    BERRY_DARK("توتي داكن", true, Color(0xFFFFA3B0)),
    COCOA_LIGHT("كاكاو فاتح", false, Color(0xFF765141)),
    COCOA_DARK("كاكاو داكن", true, Color(0xFFD8B29D));

    fun palette(systemDark: Boolean): Palette {
        val base = if (dark ?: systemDark) DarkPalette else LightPalette
        val brand = accent ?: return base
        val tint = if (base.isDark) 0.09f else 0.05f
        return base.copy(
            bg = lerp(base.bg, brand, tint),
            surface = lerp(base.surface, brand, tint * 0.65f),
            surfaceHigh = lerp(base.surfaceHigh, brand, tint),
            surfaceTop = lerp(base.surfaceTop, brand, tint * 1.25f),
            stroke = lerp(base.stroke, brand, tint * 1.4f),
            mint = brand,
            hero = if (base.isDark) listOf(lerp(base.bg, brand, 0.23f), lerp(base.bg, brand, 0.12f))
                else listOf(brand, lerp(brand, Color.Black, 0.26f)),
            onBrand = if (base.isDark) base.bg else Color.White,
        )
    }
}

@Composable
fun NabdTheme(mode: ThemeMode, content: @Composable () -> Unit) {
    val p = mode.palette(isSystemInDarkTheme())
    val dark = p.isDark
    SideEffect { NabdColors.palette = p }
    NabdColors.palette = p
    val scheme = if (dark) {
        darkColorScheme(
            primary = p.mint, onPrimary = p.onBrand, primaryContainer = p.mint.copy(alpha = 0.2f),
            onPrimaryContainer = p.mint, secondary = p.cyan, tertiary = p.gold,
            background = p.bg, onBackground = p.text, surface = p.surface, onSurface = p.text,
            surfaceVariant = p.surfaceHigh, onSurfaceVariant = p.textDim,
            surfaceContainerLowest = p.bg, surfaceContainerLow = p.surface, surfaceContainer = p.surface,
            surfaceContainerHigh = p.surfaceHigh, surfaceContainerHighest = p.surfaceTop,
            outline = p.stroke, outlineVariant = p.stroke, error = p.danger,
        )
    } else {
        lightColorScheme(
            primary = p.mint, onPrimary = Color.White, primaryContainer = p.mint.copy(alpha = 0.14f),
            onPrimaryContainer = p.mint, secondary = p.cyan, tertiary = p.gold,
            background = p.bg, onBackground = p.text, surface = p.surface, onSurface = p.text,
            surfaceVariant = p.surfaceTop, onSurfaceVariant = p.textDim,
            surfaceContainerLowest = Color.White, surfaceContainerLow = p.surface, surfaceContainer = p.surface,
            surfaceContainerHigh = p.surfaceTop, surfaceContainerHighest = p.surfaceTop,
            outline = p.stroke, outlineVariant = p.stroke, error = p.danger,
        )
    }
    MaterialTheme(colorScheme = scheme, typography = typography, content = content)
}
