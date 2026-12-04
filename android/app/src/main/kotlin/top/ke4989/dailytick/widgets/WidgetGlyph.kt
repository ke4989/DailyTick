package top.ke4989.dailytick.widgets

internal enum class WidgetGlyphFace { LATIN, CJK, EMOJI }

/** Emoji stays on the system emoji face; CJK never falls through to the theme font. */
internal fun widgetGlyphFace(codePoint: Int) = when {
    codePoint in 0x3400..0x9FFF || codePoint in 0xF900..0xFAFF || codePoint in 0x3000..0x303F ||
        codePoint in 0xFF00..0xFFEF || codePoint in 0x3040..0x30FF || codePoint in 0xAC00..0xD7AF -> WidgetGlyphFace.CJK
    codePoint == 0x200D || codePoint == 0xFE0F || codePoint in 0x1F000..0x1FAFF || codePoint in 0x2600..0x27BF -> WidgetGlyphFace.EMOJI
    else -> WidgetGlyphFace.LATIN
}

/** Completion changes the ring only. A 1×1 center icon always belongs to the habit. */
internal fun showsHabitIcon(@Suppress("UNUSED_PARAMETER") kind: WidgetKind, @Suppress("UNUSED_PARAMETER") done: Boolean) = true

internal fun showsCompletionMark(kind: WidgetKind, done: Boolean) = done && kind != WidgetKind.COMPACT
