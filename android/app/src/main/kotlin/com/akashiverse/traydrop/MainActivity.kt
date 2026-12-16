package com.akashiverse.traydrop

import android.content.Context
import android.net.wifi.WifiManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.Inet4Address
import java.net.NetworkInterface

class MainActivity : FlutterActivity() {
    private var multicastLock: WifiManager.MulticastLock? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getShareBenchmark" -> result.success(getShareBenchmark())
                    "clearShareVaultTest" -> result.success(clearShareVaultTest())
                    "acquireMulticastLock" -> result.success(acquireMulticastLock())
                    "releaseMulticastLock" -> result.success(releaseMulticastLock())
                    "getNetworkInterfaces" -> result.success(getNetworkInterfaces())
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        releaseMulticastLock()
        super.onDestroy()
    }

    private fun getShareBenchmark(): Map<String, Any?> {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val hasData = prefs.contains("timestampMs")
        val fileName = prefs.getString("lastFileName", "") ?: ""
        val bytes = prefs.getLong("lastBytes", 0L)
        val elapsedMicros = prefs.getLong("lastElapsedMicros", -1L)
        val elapsedMs = if (elapsedMicros >= 0L) {
            elapsedMicros / 1_000.0
        } else {
            prefs.getString("lastElapsedMs", "0.0")?.toDoubleOrNull() ?: 0.0
        }
        val fileCount = prefs.getInt("lastFileCount", 0)
        val timestampMs = prefs.getLong("timestampMs", 0L)

        val vaultDir = File(filesDir, "vault_test")
        var vaultFileCount = 0
        var vaultTotalBytes = 0L
        if (vaultDir.exists() && vaultDir.isDirectory) {
            vaultDir.listFiles()?.forEach { file ->
                if (file.isFile) {
                    vaultFileCount++
                    vaultTotalBytes += file.length()
                }
            }
        }

        return mapOf(
            "hasData" to hasData,
            "fileName" to fileName,
            "bytes" to bytes,
            "elapsedMs" to elapsedMs,
            "fileCount" to fileCount,
            "timestampMs" to timestampMs,
            "vaultFileCount" to vaultFileCount,
            "vaultTotalBytes" to vaultTotalBytes
        )
    }

    private fun clearShareVaultTest(): Boolean {
        val vaultDir = File(filesDir, "vault_test")
        if (vaultDir.exists()) {
            vaultDir.listFiles()?.forEach { it.deleteRecursively() }
        }
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .clear()
            .apply()
        return true
    }

    private fun acquireMulticastLock(): Boolean {
        return try {
            val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                ?: return false
            val lock = multicastLock ?: wifiManager.createMulticastLock("traydrop_spike").apply {
                setReferenceCounted(false)
                multicastLock = this
            }
            if (!lock.isHeld) {
                lock.acquire()
            }
            lock.isHeld
        } catch (_: Exception) {
            false
        }
    }

    private fun releaseMulticastLock(): Boolean {
        return try {
            multicastLock?.let { lock ->
                if (lock.isHeld) {
                    lock.release()
                }
            }
            true
        } catch (_: Exception) {
            true
        }
    }

    private fun getNetworkInterfaces(): Map<String, Any?> {
        val ips = mutableListOf<String>()
        val interfaces = mutableListOf<String>()
        var suggestedTargetIp = ""

        try {
            val enumInterfaces = NetworkInterface.getNetworkInterfaces()
            while (enumInterfaces != null && enumInterfaces.hasMoreElements()) {
                val nif = enumInterfaces.nextElement()
                if (!nif.isUp || nif.isLoopback) continue

                for (ifAddr in nif.interfaceAddresses) {
                    val addr = ifAddr.address
                    if (addr is Inet4Address && !addr.isLoopbackAddress) {
                        val ip = addr.hostAddress ?: continue
                        val prefix = ifAddr.networkPrefixLength
                        val broadcast = ifAddr.broadcast?.hostAddress
                        ips.add(ip)
                        val detail = if (broadcast != null) {
                            "${nif.name}: $ip/$prefix (bcast $broadcast)"
                        } else {
                            "${nif.name}: $ip/$prefix"
                        }
                        interfaces.add(detail)
                        if (suggestedTargetIp.isEmpty()) {
                            val parts = ip.split(".")
                            if (parts.size == 4) {
                                suggestedTargetIp = "${parts[0]}.${parts[1]}.${parts[2]}.1"
                            }
                        }
                    }
                }
            }
        } catch (_: Exception) {
            // Return whatever was collected.
        }

        return mapOf(
            "ips" to ips,
            "interfaces" to interfaces,
            "suggestedTargetIp" to suggestedTargetIp
        )
    }

    companion object {
        private const val CHANNEL_NAME = "com.akashiverse.traydrop/spike"
        private const val PREFS_NAME = "traydrop_spike_prefs"
    }
}
