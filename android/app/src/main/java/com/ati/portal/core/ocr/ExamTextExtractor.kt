package com.ati.portal.core.ocr

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import com.google.android.gms.tasks.Task
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.Text
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

class ExamTextExtractor(context: Context) {
    private val appContext = context.applicationContext
    private val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)

    suspend fun extractText(uri: Uri): String = withContext(Dispatchers.IO) {
        val mimeType = appContext.contentResolver.getType(uri).orEmpty()
        if (mimeType == "application/pdf" || uri.toString().endsWith(".pdf", ignoreCase = true)) {
            extractPdfText(uri)
        } else {
            extractImageText(uri)
        }
    }

    private suspend fun extractImageText(uri: Uri): String {
        val bitmap = appContext.contentResolver.openInputStream(uri)?.use { inputStream ->
            BitmapFactory.decodeStream(inputStream)
        } ?: error("Dosya görüntü olarak okunamadı.")

        return recognize(bitmap).also {
            bitmap.recycle()
        }
    }

    private suspend fun extractPdfText(uri: Uri): String {
        val descriptor = appContext.contentResolver.openFileDescriptor(uri, "r")
            ?: error("PDF dosyası açılamadı.")

        return descriptor.use { parcelFileDescriptor ->
            PdfRenderer(parcelFileDescriptor).use { renderer ->
                buildString {
                    for (pageIndex in 0 until renderer.pageCount) {
                        renderer.openPage(pageIndex).use { page ->
                            val bitmap = Bitmap.createBitmap(
                                page.width * PDF_RENDER_SCALE,
                                page.height * PDF_RENDER_SCALE,
                                Bitmap.Config.ARGB_8888
                            )
                            bitmap.eraseColor(Color.WHITE)
                            page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)

                            appendLine(recognize(bitmap))
                            bitmap.recycle()
                        }
                    }
                }
            }
        }
    }

    private suspend fun recognize(bitmap: Bitmap): String {
        val image = InputImage.fromBitmap(bitmap, 0)
        return recognizer.process(image).await().text
    }

    private suspend fun <T> Task<T>.await(): T {
        if (isComplete) {
            exception?.let { throw it }
            @Suppress("UNCHECKED_CAST")
            return result as T
        }

        return suspendCancellableCoroutine { continuation ->
            addOnSuccessListener { value -> continuation.resume(value) }
            addOnFailureListener { error -> continuation.resumeWithException(error) }
            addOnCanceledListener { continuation.cancel() }
        }
    }

    private companion object {
        const val PDF_RENDER_SCALE = 2
    }
}
