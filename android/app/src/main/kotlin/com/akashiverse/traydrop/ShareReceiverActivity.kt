package com.akashiverse.traydrop

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.OpenableColumns
import android.util.Log
import android.widget.Toast
import java.io.File
import java.io.FileOutputStream
import java.util.Locale

class ShareReceiverActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        val startNs = SystemClock.elapsedRealtimeNanos()
        super.onCreate(savedInstanceState)

        val vaultDir = File(filesDir, "vault_test").apply { mkdirs() }
        var totalBytes = 0L
        var fileCount = 0
        var lastFileName = ""

        try {
            val currentIntent = intent
            val action = currentIntent?.action
            val uris = extractUris(currentIntent, action)

            if (uris.isNotEmpty()) {
                val buffer = ByteArray(64 * 1024)
                for (uri in uris) {
                    val rawName = resolveDisplayName(uri)
                    val safeName = sanitizeFileName(rawName)
                    val targetFile = uniqueTargetFile(vaultDir, safeName)
                    contentResolver.openInputStream(uri)?.use { input ->
                        FileOutputStream(targetFile).use { output ->
                            while (true) {
                                val read = input.read(buffer)
                                if (read <= 0) break
                                output.write(buffer, 0, read)
                                totalBytes += read
                            }
                        }
                    }
                    lastFileName = targetFile.name
                    fileCount++
                }
            } else if (action == Intent.ACTION_SEND) {
                val sharedText = currentIntent.getStringExtra(Intent.EXTRA_TEXT)
                if (!sharedText.isNullOrEmpty()) {
                    val targetFile = uniqueTargetFile(
                        vaultDir,
                        "shared_text_${System.currentTimeMillis()}.txt"
                    )
                    val textBytes = sharedText.toByteArray(Charsets.UTF_8)
                    FileOutputStream(targetFile).use { output ->
                        output.write(textBytes)
                    }
                    totalBytes = textBytes.size.toLong()
                    lastFileName = targetFile.name
                    fileCount = 1
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to receive shared content", e)
        }

        val elapsedNs = SystemClock.elapsedRealtimeNanos() - startNs
        val elapsedMs = elapsedNs / 1_000_000.0
        val elapsedMicros = elapsedNs / 1_000L
        val nowMs = System.currentTimeMillis()

        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString("lastFileName", lastFileName)
            .putLong("lastBytes", totalBytes)
            .putString("lastElapsedMs", elapsedMs.toString())
            .putLong("lastElapsedMicros", elapsedMicros)
            .putInt("lastFileCount", fileCount)
            .putLong("timestampMs", nowMs)
            .apply()

        val formattedMs = String.format(Locale.US, "%.1f", elapsedMs)
        Log.i(
            TAG,
            "Saved $fileCount file(s) ($totalBytes bytes, last=$lastFileName) in ${formattedMs}ms"
        )
        Toast.makeText(
            applicationContext,
            "TrayDrop saved in ${formattedMs}ms",
            Toast.LENGTH_SHORT
        ).show()

        finish()
    }

    @Suppress("DEPRECATION")
    private fun extractUris(intent: Intent?, action: String?): List<Uri> {
        if (intent == null) return emptyList()
        return when (action) {
            Intent.ACTION_SEND -> {
                val uri = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM)
                }
                if (uri != null) listOf(uri) else emptyList()
            }
            Intent.ACTION_SEND_MULTIPLE -> {
                val list = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM)
                }
                list?.filterNotNull() ?: emptyList()
            }
            else -> emptyList()
        }
    }

    private fun resolveDisplayName(uri: Uri): String? {
        if (uri.scheme == "content") {
            contentResolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME),
                null,
                null,
                null
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (idx >= 0) {
                        val name = cursor.getString(idx)
                        if (!name.isNullOrBlank()) return name
                    }
                }
            }
        }
        return uri.lastPathSegment
    }

    private fun sanitizeFileName(rawName: String?): String {
        val cleaned = rawName
            ?.substringAfterLast('/')
            ?.replace(Regex("[^a-zA-Z0-9._-]"), "_")
            ?.trim('_')
        return if (cleaned.isNullOrBlank()) {
            "shared_${System.currentTimeMillis()}.bin"
        } else {
            cleaned
        }
    }

    private fun uniqueTargetFile(dir: File, fileName: String): File {
        val candidate = File(dir, fileName)
        if (!candidate.exists()) return candidate
        val dotIdx = fileName.lastIndexOf('.')
        val base = if (dotIdx > 0) fileName.substring(0, dotIdx) else fileName
        val ext = if (dotIdx > 0) fileName.substring(dotIdx) else ""
        return File(dir, "${base}_${System.currentTimeMillis()}$ext")
    }

    companion object {
        private const val TAG = "TrayDropSpike"
        private const val PREFS_NAME = "traydrop_spike_prefs"
    }
}
