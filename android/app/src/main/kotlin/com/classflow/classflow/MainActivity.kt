package com.classflow.classflow

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Matrix
import android.graphics.Paint
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import com.googlecode.tesseract.android.TessBaseAPI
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
import java.io.ByteArrayOutputStream
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "com.classflow.app/widgets"
    private val reqPickFont = 4401
    private var pendingFontResult: MethodChannel.Result? = null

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
                    "recognizeScheduleImage" -> {
                        val imagePath = call.argument<String>("path") ?: ""
                        if (imagePath.isEmpty()) {
                            result.error("INVALID_PATH", "Путь к изображению пуст", null)
                            return@setMethodCallHandler
                        }
                        Thread {
                            try {
                                val ocrResult = runScheduleOcr(imagePath)
                                runOnUiThread { result.success(ocrResult) }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("OCR_ERROR", e.message ?: "Ошибка распознавания", null)
                                }
                            }
                        }.start()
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
                contentResolver.openInputStream(uri)?.use { input ->
                    outFile.outputStream().use { output ->
                        input.copyTo(output)
                    }
                }
                res.success(mapOf("path" to outFile.absolutePath, "name" to name))
            } catch (e: Exception) {
                res.error("READ_ERR", e.message ?: "Ошибка чтения файла", null)
            }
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

    private fun ensureTessData(): String {
        val baseDir = File(filesDir, "tesseract")
        val tessDir = File(baseDir, "tessdata")
        if (!tessDir.exists()) tessDir.mkdirs()

        for (lang in listOf("rus", "eng")) {
            val fileName = "$lang.traineddata"
            val target = File(tessDir, fileName)
            if (!target.exists() || target.length() < 1024L) {
                assets.open("tessdata/$fileName").use { input ->
                    target.outputStream().use { output ->
                        input.copyTo(output)
                    }
                }
            }
        }
        return baseDir.absolutePath
    }

    private fun loadAndPreprocessBitmap(path: String): Bitmap {
        val opts = BitmapFactory.Options().apply {
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }
        var bmp = BitmapFactory.decodeFile(path, opts)
            ?: throw IllegalArgumentException("Не удалось открыть изображение")

        // Apply EXIF rotation if present
        try {
            val exif = ExifInterface(path)
            val orientation = exif.getAttributeInt(
                ExifInterface.TAG_ORIENTATION,
                ExifInterface.ORIENTATION_NORMAL
            )
            val angle = when (orientation) {
                ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                else -> 0f
            }
            if (angle != 0f) {
                val matrix = Matrix().apply { postRotate(angle) }
                val rotated = Bitmap.createBitmap(bmp, 0, 0, bmp.width, bmp.height, matrix, true)
                if (rotated !== bmp) bmp.recycle()
                bmp = rotated
            }
        } catch (_: Exception) {}

        // Scale to optimal OCR resolution (around 1600..2400px on longer side)
        val maxSide = maxOf(bmp.width, bmp.height)
        val targetSide = when {
            maxSide < 1200 -> 1800
            maxSide > 2600 -> 2400
            else -> maxSide
        }
        if (targetSide != maxSide) {
            val scale = targetSide.toFloat() / maxSide.toFloat()
            val nw = (bmp.width * scale).toInt().coerceAtLeast(1)
            val nh = (bmp.height * scale).toInt().coerceAtLeast(1)
            val scaled = Bitmap.createScaledBitmap(bmp, nw, nh, true)
            if (scaled !== bmp) bmp.recycle()
            bmp = scaled
        }

        // Convert to high-contrast grayscale for cleaner text edges
        val out = Bitmap.createBitmap(bmp.width, bmp.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val cm = ColorMatrix()
        cm.setSaturation(0f)
        val contrast = 1.45f
        val translate = (-0.5f * contrast + 0.5f) * 255f
        val contrastMatrix = ColorMatrix(
            floatArrayOf(
                contrast, 0f, 0f, 0f, translate,
                0f, contrast, 0f, 0f, translate,
                0f, 0f, contrast, 0f, translate,
                0f, 0f, 0f, 1f, 0f
            )
        )
        cm.postConcat(contrastMatrix)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            colorFilter = ColorMatrixColorFilter(cm)
        }
        canvas.drawBitmap(bmp, 0f, 0f, paint)
        bmp.recycle()
        return out
    }

    private fun runScheduleOcr(path: String): Map<String, Any> {
        val dataPath = ensureTessData()
        val bitmap = loadAndPreprocessBitmap(path)
        val imgW = bitmap.width
        val imgH = bitmap.height
        val api = TessBaseAPI()
        val lines = mutableListOf<Map<String, Any>>()
        var fullText = ""

        try {
            if (!api.init(dataPath, "rus+eng")) {
                throw IllegalStateException("Не удалось инициализировать OCR")
            }
            api.pageSegMode = TessBaseAPI.PageSegMode.PSM_AUTO
            api.setImage(bitmap)
            fullText = api.utF8Text ?: ""

            val iter = api.resultIterator
            if (iter != null) {
                iter.begin()
                do {
                    val lineText = iter.getUTF8Text(TessBaseAPI.PageIteratorLevel.RIL_TEXTLINE)
                        ?.trim()
                        ?: ""
                    val box = iter.getBoundingBox(TessBaseAPI.PageIteratorLevel.RIL_TEXTLINE)
                    if (lineText.isNotEmpty() && box != null && box.size >= 4) {
                        lines.add(
                            mapOf(
                                "text" to lineText,
                                "x" to box[0],
                                "y" to box[1],
                                "w" to (box[2] - box[0]),
                                "h" to (box[3] - box[1])
                            )
                        )
                    }
                } while (iter.next(TessBaseAPI.PageIteratorLevel.RIL_TEXTLINE))
                iter.delete()
            }
        } finally {
            api.recycle()
            bitmap.recycle()
        }

        return mapOf(
            "text" to fullText,
            "imgW" to imgW,
            "imgH" to imgH,
            "lines" to lines
        )
    }
}
