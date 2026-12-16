package com.akashiverse.traydrop

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.net.Uri
import android.net.wifi.WifiManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppInfo" -> result.success(getAppInfo())
                    "canRequestPackageInstalls" -> result.success(canRequestPackageInstalls())
                    "openInstallPermissionSettings" -> {
                        openInstallPermissionSettings()
                        result.success(true)
                    }
                    "installApk" -> {
                        val apkPath = call.argument<String>("apkPath")
                        if (apkPath.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "apkPath is required", null)
                        } else {
                            try {
                                result.success(installApk(apkPath))
                            } catch (e: Exception) {
                                result.error("INSTALL_FAILED", e.message, null)
                            }
                        }
                    }
                    "openUrl" -> {
                        val url = call.argument<String>("url")
                        if (url.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "url is required", null)
                        } else {
                            result.success(openUrl(url))
                        }
                    }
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

    private fun getAppInfo(): Map<String, Any> {
        val pkgInfo = packageManager.getPackageInfo(packageName, 0)
        val versionName = pkgInfo.versionName ?: "0.0.0"
        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            pkgInfo.longVersionCode.toInt()
        } else {
            @Suppress("DEPRECATION")
            pkgInfo.versionCode
        }
        val installerPackage = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            try {
                packageManager.getInstallSourceInfo(packageName).installingPackageName
            } catch (_: Exception) {
                null
            }
        } else {
            @Suppress("DEPRECATION")
            packageManager.getInstallerPackageName(packageName)
        }
        return mapOf(
            "versionName" to versionName,
            "versionCode" to versionCode,
            "sdkInt" to Build.VERSION.SDK_INT,
            "cacheDirPath" to cacheDir.absolutePath,
            "isSelfInstaller" to (installerPackage == packageName)
        )
    }

    private fun canRequestPackageInstalls(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun openInstallPermissionSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        }
    }

    private fun installApk(apkPath: String): String {
        val apkFile = File(apkPath)
        if (!apkFile.exists() || !apkFile.isFile) {
            throw IllegalArgumentException("APK file not found: $apkPath")
        }
        if (!canRequestPackageInstalls()) {
            return "permission_required"
        }

        val packageInstaller = packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(
            PackageInstaller.SessionParams.MODE_FULL_INSTALL
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
        }

        val sessionId = packageInstaller.createSession(params)
        packageInstaller.openSession(sessionId).use { session ->
            session.openWrite("update.apk", 0, apkFile.length()).use { out ->
                FileInputStream(apkFile).use { input ->
                    input.copyTo(out)
                }
                session.fsync(out)
            }

            val intent = Intent(this, UpdateInstallReceiver::class.java)
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val pendingIntent = PendingIntent.getBroadcast(
                this,
                sessionId,
                intent,
                flags
            )
            session.commit(pendingIntent.intentSender)
        }

        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            "committed"
        } else {
            "pending_user_action"
        }
    }

    private fun openUrl(url: String): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    companion object {
        private const val CHANNEL_NAME = "com.akashiverse.traydrop/spike"
        private const val UPDATER_CHANNEL_NAME = "com.akashiverse.traydrop/updater"
        private const val PREFS_NAME = "traydrop_spike_prefs"
    }
}
