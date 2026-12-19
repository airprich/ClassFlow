package com.classflow.classflow

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import com.classflow.classflow.widget.NativeWidgetStyle
import com.classflow.classflow.widget.RightKind
import com.classflow.classflow.widget.StyleArt
import com.classflow.classflow.widget.StyleSpecs
import com.classflow.classflow.widget.Widget2x2
import com.classflow.classflow.widget.Widget4x2
import com.classflow.classflow.widget.Widget4x4
import com.classflow.classflow.widget.WidgetDims
import com.classflow.classflow.widget.WidgetEngine
import com.classflow.classflow.widget.WidgetLock
import com.classflow.classflow.widget.WidgetUpdater
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.File
import java.io.FileInputStream

class MainActivity : FlutterActivity() {
    private val channelName = "com.classflow.app/widgets"
    private val reqPickFont = 4401
    private val reqSaveText = 4402
    private var pendingFontResult: MethodChannel.Result? = null
    private var pendingSaveResult: MethodChannel.Result? = null
    private var pendingSaveContent: String = ""

    private val maxFontBytes = 10L * 1024L * 1024L
    private val allowedFontMagic = setOf(
        0x00010000,
        0x4F54544F, // "OTTO"
        0x74727565, // "true"
        0x74746366  // "ttcf"
    )

    private val iconAliases = mapOf(
        "classic" to "com.classflow.classflow.IconClassic",
        "neon" to "com.classflow.classflow.IconNeon",
        "cyber" to "com.classflow.classflow.IconCyber",
        "gold" to "com.classflow.classflow.IconGold",
        "newyear" to "com.classflow.classflow.IconNewYear"
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "syncData" -> {
                        val scheduleJson = call.argument<String>("scheduleJson") ?: "{}"
                        val bellsJson = call.argument<String>("bellsJson") ?: "[]"
                        val themeJson = call.argument<String>("themeJson") ?: "{}"
                        WidgetEngine.saveData(this, scheduleJson, bellsJson, themeJson)
                        WidgetUpdater.updateAll(this)
                        result.success(true)
                    }
                    "pinWidget" -> {
                        val size = call.argument<String>("size") ?: "4x2"
                        val cls = when (size) {
                            "2x2" -> Widget2x2::class.java
                            "4x4" -> Widget4x4::class.java
                            "lock" -> WidgetLock::class.java
                            else -> Widget4x2::class.java
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val mgr = AppWidgetManager.getInstance(this)
                            if (mgr.isRequestPinAppWidgetSupported) {
                                mgr.requestPinAppWidget(ComponentName(this, cls), null, null)
                                result.success(true)
                                return@setMethodCallHandler
                            }
                        }
                        result.success(false)
                    }
                    "setAppIcon" -> {
                        val iconId = call.argument<String>("iconId") ?: "classic"
                        val targetAlias = iconAliases[iconId] ?: iconAliases["classic"]!!
                        val pm = packageManager
                        for ((_, clsName) in iconAliases) {
                            val state = if (clsName == targetAlias) {
                                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                            } else {
                                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                            }
                            pm.setComponentEnabledSetting(
                                ComponentName(this, clsName),
                                state,
                                PackageManager.DONT_KILL_APP
                            )
                        }
                        result.success(true)
                    }
                    "pickFontFile" -> {
                        if (pendingFontResult != null) {
                            result.error("BUSY", "Выбор шрифта уже открыт", null)
                            return@setMethodCallHandler
                        }
                        pendingFontResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                        }
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, reqPickFont)
                    }
                    "saveTextFile" -> {
                        val fileName = call.argument<String>("fileName") ?: "classflow_chat.md"
                        val content = call.argument<String>("content") ?: ""
                        if (pendingSaveResult != null) {
                            result.error("BUSY", "Сохранение уже открыто", null)
                            return@setMethodCallHandler
                        }
                        pendingSaveResult = result
                        pendingSaveContent = content
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "text/markdown"
                            putExtra(Intent.EXTRA_TITLE, fileName)
                        }
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, reqSaveText)
                    }
                    "renderWidgetStyleArt" -> {
                        val styleId = call.argument<String>("style") ?: "neon"
                        val sizeKind = call.argument<String>("size") ?: "4x2"
                        val alpha = ((call.argument<Double>("alpha") ?: 1.0) * 255.0).toInt().coerceIn(0, 255)
                        val wDp = (call.argument<Double>("widthDp") ?: 320.0).toFloat()
                        val hDp = (call.argument<Double>("heightDp") ?: 150.0).toFloat()
                        val style = NativeWidgetStyle.fromId(styleId)
                        val spec = StyleSpecs.of(style)
                        val right = if (sizeKind == "4x2") spec.right else RightKind.NONE
                        val bottom = if (sizeKind == "4x2") spec.bottomRow else false
                        val bmp = StyleArt.background(style, WidgetDims(wDp, hDp), alpha, right, bottom)
                        val baos = ByteArrayOutputStream()
                        bmp.compress(Bitmap.CompressFormat.PNG, 100, baos)
                        bmp.recycle()
                        result.success(baos.toByteArray())
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == reqPickFont) {
            val res = pendingFontResult ?: return
            pendingFontResult = null
            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                res.success(null)
                return
            }
            val uri: Uri = data.data!!
            val name = queryFileName(uri) ?: "custom_font.ttf"
            if (!name.lowercase().endsWith(".ttf") && !name.lowercase().endsWith(".otf")) {
                res.error("INVALID_EXT", "Выберите файл .ttf или .otf", null)
                return
            }
            try {
                val outFile = File(filesDir, "custom_user_font.ttf")
                val validationError = copyValidatedFont(uri, outFile)
                if (validationError != null) {
                    res.error("INVALID_FILE", validationError, null)
                    return
                }
                res.success(mapOf("path" to outFile.absolutePath, "name" to name))
            } catch (e: Exception) {
                res.error("READ_ERR", e.message ?: "Ошибка чтения файла", null)
            }
        } else if (requestCode == reqSaveText) {
            val res = pendingSaveResult ?: return
            val content = pendingSaveContent
            pendingSaveResult = null
            pendingSaveContent = ""
            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                res.success(false)
                return
            }
            try {
                contentResolver.openOutputStream(data.data!!)?.use { out ->
                    out.write(content.toByteArray(Charsets.UTF_8))
                }
                res.success(true)
            } catch (e: Exception) {
                res.error("WRITE_ERR", e.message ?: "Ошибка записи файла", null)
            }
        }
    }

    private fun copyValidatedFont(uri: Uri, outFile: File): String? {
        val tempFile = File(outFile.parentFile, "${outFile.name}.tmp")
        try {
            val input = contentResolver.openInputStream(uri) ?: return "Не удалось открыть файл"
            input.use { src ->
                tempFile.outputStream().use { dst ->
                    src.copyTo(dst)
                }
            }
            if (tempFile.length() > maxFontBytes) {
                tempFile.delete()
                return "Файл шрифта превышает допустимый размер (10 МБ)"
            }
            DataInputStream(BufferedInputStream(FileInputStream(tempFile))).use { dis ->
                val magic = try {
                    dis.readInt()
                } catch (_: Exception) {
                    tempFile.delete()
                    return "Файл шрифта повреждён"
                }
                if (magic !in allowedFontMagic) {
                    tempFile.delete()
                    return "Недопустимый формат файла шрифта"
                }
            }
            if (outFile.exists()) outFile.delete()
            if (!tempFile.renameTo(outFile)) {
                tempFile.delete()
                return "Не удалось сохранить файл шрифта"
            }
            return null
        } catch (e: Exception) {
            tempFile.delete()
            return e.message ?: "Ошибка чтения файла"
        }
    }

    private fun queryFileName(uri: Uri): String? {
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (idx >= 0 && cursor.moveToFirst()) {
                return cursor.getString(idx)
            }
        }
        return uri.lastPathSegment
    }
}
