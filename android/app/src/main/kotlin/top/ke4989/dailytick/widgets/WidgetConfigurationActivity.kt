package top.ke4989.dailytick.widgets

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.content.res.ColorStateList
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.text.TextUtils
import android.view.Gravity
import android.view.View
import android.view.WindowInsets
import android.widget.CheckBox
import android.widget.LinearLayout
import android.widget.RadioButton
import android.widget.RadioGroup
import android.widget.ScrollView
import android.widget.TextView
import org.json.JSONObject
import top.ke4989.dailytick.MainActivity
import top.ke4989.dailytick.R
import java.util.UUID

class WidgetConfigurationActivity : Activity() {
    private var choices = emptyList<JSONObject>()
    private var selectedUuid: String? = null
    private var fields = 0
    private var allowed = 0
    private lateinit var root: LinearLayout
    private var id = AppWidgetManager.INVALID_APPWIDGET_ID

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setResult(RESULT_CANCELED)
        id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        val kind = WidgetRegistry.kind(this, id) ?: run { finish(); return }
        val config = WidgetStore.get(this).config(id)
        selectedUuid = savedInstanceState?.getString("uuid") ?: config?.uuid
        allowed = kind.allowedFields(0)
        fields = savedInstanceState?.getInt("fields") ?: config?.fields?.let { kind.migrateFields(it) } ?: kind.defaultFields(0)
        root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(paddingUnit() * 2, paddingUnit() * 2, paddingUnit() * 2, paddingUnit() * 3)
        }
        val scroll = ScrollView(this).apply {
            addView(root)
            setBackgroundColor(getColor(R.color.widget_surface))
            setOnApplyWindowInsetsListener { _, insets ->
                if (Build.VERSION.SDK_INT >= 30) {
                    val bars = insets.getInsets(WindowInsets.Type.systemBars())
                    root.setPadding(paddingUnit() * 2 + bars.left, paddingUnit() * 2 + bars.top, paddingUnit() * 2 + bars.right, paddingUnit() * 3 + bars.bottom)
                } else {
                    @Suppress("DEPRECATION")
                    root.setPadding(paddingUnit() * 2 + insets.systemWindowInsetLeft, paddingUnit() * 2 + insets.systemWindowInsetTop, paddingUnit() * 2 + insets.systemWindowInsetRight, paddingUnit() * 3 + insets.systemWindowInsetBottom)
                }
                insets
            }
        }
        setContentView(scroll)
        load()
    }
    private fun paddingUnit() = resources.getDimensionPixelSize(R.dimen.widget_padding)
    private fun label(text: String, size: Float = 16f) = TextView(this).apply {
        this.text = text; textSize = size; setTextColor(getColor(R.color.widget_ink))
        setPadding(0, paddingUnit(), 0, paddingUnit())
    }
    private fun button(text: String, action: () -> Unit) = TextView(this).apply {
        this.text = text; gravity = Gravity.CENTER; textSize = 15f
        setTextColor(getColor(R.color.widget_on_button))
        background = GradientDrawable().apply { cornerRadius = resources.getDimension(R.dimen.widget_radius); setColor(getColor(R.color.widget_button)) }
        setPadding(paddingUnit() * 2, paddingUnit() * 2, paddingUnit() * 2, paddingUnit() * 2)
        isClickable = true; isFocusable = true; setOnClickListener { action() }
    }
    private fun load() {
        root.removeAllViews(); root.addView(label("正在读取习惯"))
        val day = WidgetScheduler.today()
        WidgetScheduler.request(this, "query", mapOf("today" to day)) { result ->
            if (isFinishing || isDestroyed) return@request
            result.success { value ->
                WidgetStore.get(this).snapshot(value, day)
                choices = (value as List<*>).map { JSONObject(it as Map<*, *>) }
                    .filter { it.optString("status") != "archived" && it.optString("uuid").isNotEmpty() }
                render()
            }
            result.failure {
                root.removeAllViews(); root.addView(label("无法读取习惯")); root.addView(button("重试", ::load))
            }
        }
    }
    private fun render() {
        root.removeAllViews(); root.addView(label("选择习惯", 20f))
        if (choices.isEmpty()) {
            root.addView(label("暂无可选习惯"))
            root.addView(button("打开应用") { startActivity(Intent(this, MainActivity::class.java)); finish() })
            return
        }
        val group = RadioGroup(this)
        val save = button("保存", ::save)
        fun selectionState() { save.isEnabled = choices.any { it.optString("uuid") == selectedUuid }; save.alpha = if (save.isEnabled) 1f else 0.45f }
        choices.forEach { habit ->
            val state = when (habit.optString("status")) { "beforeStart" -> " · 尚未开始"; "afterEnd" -> " · 已结束"; else -> "" }
            group.addView(RadioButton(this).apply {
                id = View.generateViewId()
                text = "${habit.optString("emoji")}  ${habit.optString("name").ifBlank { "未命名习惯" }}$state"
                setTextColor(getColor(R.color.widget_ink)); buttonTintList = ColorStateList.valueOf(getColor(R.color.widget_button))
                maxLines = 2; ellipsize = TextUtils.TruncateAt.END
                minimumHeight = resources.getDimensionPixelSize(R.dimen.widget_buttonExtent) + paddingUnit()
                isChecked = habit.optString("uuid") == selectedUuid
                setOnCheckedChangeListener { _, checked -> if (checked) { selectedUuid = habit.getString("uuid"); selectionState() } }
            })
        }
        root.addView(group)
        root.addView(label("显示内容", 18f))
        listOf(WidgetFields.DESCRIPTION to "描述", WidgetFields.PERIOD to "本周和本月", WidgetFields.HEATMAP to "近期热力图").forEach { (bit, title) ->
            if (allowed and bit != 0) root.addView(CheckBox(this).apply {
                text = title; isChecked = fields and bit != 0; setTextColor(getColor(R.color.widget_ink))
                buttonTintList = ColorStateList.valueOf(getColor(R.color.widget_button))
                setOnCheckedChangeListener { _, checked -> fields = if (checked) fields or bit else fields and bit.inv() }
            })
        }
        selectionState(); root.addView(save)
    }
    private fun save() {
        val uuid = selectedUuid ?: return
        if (WidgetRegistry.kind(this, id) == null) { root.addView(label("小部件已移除")); return }
        try {
            WidgetStore.get(this).save(WidgetConfig(id, uuid, fields, UUID.randomUUID().toString()))
        } catch (failure: Exception) {
            root.addView(label("设置未保存，请重试")); return
        }
        WidgetRenderer.update(this, id, "configured")
        WidgetScheduler.refresh(this)
        setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id))
        finish()
    }
    override fun onSaveInstanceState(outState: Bundle) {
        outState.putString("uuid", selectedUuid); outState.putInt("fields", fields)
        super.onSaveInstanceState(outState)
    }
}
