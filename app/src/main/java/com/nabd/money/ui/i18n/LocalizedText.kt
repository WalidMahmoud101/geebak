package com.nabd.money.ui.i18n

import android.content.Context
import androidx.compose.material3.LocalTextStyle
import androidx.compose.material3.Text as MaterialText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.TextUnit
import org.json.JSONObject

/** Presentation-only translations. Stored categories, merchant names, and transaction text stay intact. */
object Language {
    var current by mutableStateOf("ar")
    private var exact: Map<String, String> = emptyMap()
    private var templates: List<Pair<Regex, String>> = emptyList()
    private val placeholder = Regex("\\$\\{[^}]*\\}|\\$[A-Za-z_][A-Za-z_0-9]*")

    fun initialize(context: Context) {
        val json = JSONObject(context.assets.open("ui_en.json").bufferedReader().use { it.readText() })
        val direct = mutableMapOf<String, String>()
        val dynamic = mutableListOf<Pair<Regex, String>>()
        json.keys().forEach { source ->
            val english = json.getString(source)
            if (source == english) return@forEach
            val matches = placeholder.findAll(source).toList()
            if (matches.isEmpty()) {
                direct[source] = english
            } else {
                val pattern = buildString {
                    append('^')
                    var cursor = 0
                    for (m in matches) {
                        append(Regex.escape(source.substring(cursor, m.range.first)))
                        append("(.*?)")
                        cursor = m.range.last + 1
                    }
                    append(Regex.escape(source.substring(cursor)))
                    append('$')
                }
                dynamic += Regex(pattern, RegexOption.DOT_MATCHES_ALL) to english
            }
        }
        exact = direct
        templates = dynamic.sortedByDescending { it.first.pattern.length }
    }

    fun translate(text: String): String {
        if (current != "en") return text
        exact[text]?.let { return it }
        for ((pattern, english) in templates) {
            val match = pattern.matchEntire(text) ?: continue
            var result = english
            for (i in 1 until match.groupValues.size) {
                val value = match.groupValues[i]
                result = result.replace("ZXQ${i - 1}XZ", exact[value] ?: value)
            }
            return result
        }
        return text
    }
}

@Composable
fun Text(
    text: String,
    modifier: Modifier = Modifier,
    color: Color = Color.Unspecified,
    fontSize: TextUnit = TextUnit.Unspecified,
    fontStyle: FontStyle? = null,
    fontWeight: FontWeight? = null,
    fontFamily: FontFamily? = null,
    letterSpacing: TextUnit = TextUnit.Unspecified,
    textDecoration: TextDecoration? = null,
    textAlign: TextAlign? = null,
    lineHeight: TextUnit = TextUnit.Unspecified,
    overflow: TextOverflow = TextOverflow.Clip,
    softWrap: Boolean = true,
    maxLines: Int = Int.MAX_VALUE,
    minLines: Int = 1,
    onTextLayout: (TextLayoutResult) -> Unit = {},
    style: TextStyle = LocalTextStyle.current,
    translate: Boolean = true,
) {
    MaterialText(
        text = if (translate) Language.translate(text) else text, modifier = modifier, color = color, fontSize = fontSize,
        fontStyle = fontStyle, fontWeight = fontWeight, fontFamily = fontFamily,
        letterSpacing = letterSpacing, textDecoration = textDecoration, textAlign = textAlign,
        lineHeight = lineHeight, overflow = overflow, softWrap = softWrap, maxLines = maxLines,
        minLines = minLines, onTextLayout = onTextLayout, style = style,
    )
}
