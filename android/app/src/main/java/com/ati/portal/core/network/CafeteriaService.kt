package com.ati.portal.core.network

import com.ati.portal.core.model.CafeteriaMenu
import com.ati.portal.core.model.CafeteriaParser
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.OkHttpClient
import okhttp3.Request
import java.io.IOException
import java.nio.charset.Charset
import java.util.concurrent.TimeUnit

sealed interface CafeteriaResult {
    data class Success(val menu: CafeteriaMenu) : CafeteriaResult
    data class NetworkError(val message: String) : CafeteriaResult
    data object ParseError : CafeteriaResult
}

class CafeteriaService(
    private val client: OkHttpClient = OkHttpClient.Builder()
        .connectTimeout(30, TimeUnit.SECONDS)
        .readTimeout(30, TimeUnit.SECONDS)
        .build()
) {
    suspend fun fetchMenu(): CafeteriaResult = withContext(Dispatchers.IO) {
        try {
            val request = Request.Builder()
                .url(BASE_URL)
                .get()
                .build()

            client.newCall(request).execute().use { response ->
                if (!response.isSuccessful) {
                    return@withContext CafeteriaResult.NetworkError("Yemek listesine ulaşılamadı.")
                }
                val bytes = response.body?.bytes()
                    ?: return@withContext CafeteriaResult.NetworkError("Yemek listesi boş döndü.")
                val html = decodeHtml(bytes)
                CafeteriaResult.Success(CafeteriaParser.parseMenu(html))
            }
        } catch (error: IOException) {
            CafeteriaResult.NetworkError("Ağ bağlantısı kurulamadı.")
        } catch (error: Exception) {
            CafeteriaResult.ParseError
        }
    }

    private fun decodeHtml(bytes: ByteArray): String {
        return runCatching { bytes.toString(Charset.forName("windows-1254")) }.getOrNull()
            ?: bytes.toString(Charsets.UTF_8)
    }

    private companion object {
        const val BASE_URL = "https://yemekhane.cu.edu.tr"
    }
}
